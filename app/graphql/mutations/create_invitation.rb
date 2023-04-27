module Mutations
  class CreateInvitation < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :email, String, required: true
    argument :phone_number, String, required: true

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false
    argument :pending_relationship_status, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true
    field :pending_invitation_token, String, null: true

    def resolve(
      email:,
      phone_number:,
      pending_partner_first_name: nil,
      pending_partner_last_name: nil,
      pending_relationship_status: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('user', 'Must be signed in')],
            pending_invitation_token: nil
          )
        )
      end

      if current_user.onboarding_partner
        log_event(
          name: 'invitation-creation-failed',
          source: 'Mutations::CreateInvitation',
          data: {
            errors: [error_response('user', 'Already has a partner')]
          }
        )
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('user', 'Already has a partner')],
            pending_invitation_token: nil
          )
        )
      end

      user_updater =
        Users::Updater.new(
          user: current_user,
          pending_partner_first_name: pending_partner_first_name,
          pending_partner_last_name: pending_partner_last_name,
          pending_relationship_status: pending_relationship_status
        )
      unless user_updater.valid_params?
        return(
          OpenStruct.new(
            invitation: nil,
            pending_invitation_token: nil,
            errors:
              user_updater.errors.map do |e|
                error_response(
                  e.keys.first.to_s.gsub('pending_partner_', ''),
                  e.values.first
                )
              end
          )
        )
      end

      upserter =
        ::Invitations::Upserter.new(
          email: email,
          phone_number: phone_number,
          sender: current_user
        )
      upserter.process

      if upserter.errors.present?
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [
              error_response(
                upserter.errors.first.keys.first,
                upserter.errors.first.values.first
              )
            ],
            pending_invitation_token: nil
          )
        )
      end

      user_updater.process

      if upserter.invitation.persisted?
        Analytics::Tracker.track_p2_invited(
          user: current_user,
          ip_address: request_ip
        )

        OpenStruct.new(
          invitation: upserter.invitation,
          errors: [],
          pending_invitation_token: nil
        )
      else
        OpenStruct.new(
          invitation: nil,
          errors: model_errors(upserter.invitation),
          pending_invitation_token: nil
        )
      end
    end
  end
end
