module Mutations
  class Login < BaseMutation
    description 'Logs in a user'

    argument :email, String, required: true
    argument :password, String, required: true
    argument :platform, String, required: false
    argument :global_tracking_id, String, required: false
    argument :duuid, String, required: false

    field :token, String, null: true
    field :global_tracking_id, String, null: true
    field :user, Types::UserType, null: true
    field :new_user, Boolean, null: true
    field :pending_invitation_token, String, null: true
    field :needs_beta_listed, Boolean, null: true

    field :errors, [Types::ErrorType], null: false

    def resolve(
      email:, password:, platform: 'mobile', global_tracking_id: nil, duuid: nil
    )
      return unless email.present? && password.present?

      pfm_user = PfmUser.find_by(email: email.downcase)
      unless pfm_user && pfm_user.valid_password?(password)
        return(
          OpenStruct.new(
            {
              user: nil,
              token: nil,
              needs_beta_listed: false,
              errors: [
                error_response('password', 'Incorrect email or password')
              ],
              new_user: false,
              pending_invitation_token: nil
            }
          )
        )
      end

      new_user = false
      user = pfm_user.user

      if !user
        unless email.include?('askzeta.com') || pfm_user.present? ||
                 BetaEmail.exists?(email: email)
          return(
            OpenStruct.new(
              {
                user: nil,
                token: nil,
                needs_beta_listed: true,
                errors: [error_response('email', 'Must be on the beta list')],
                new_user: true,
                pending_invitation_token: nil
              }
            )
          )
        end
        pending_invitation = Invitation.find_by(email: email)
        if pending_invitation
          return(
            {
              user: nil,
              token: pfm_user.auth_token,
              needs_beta_listed: false,
              errors: [],
              pending_invitation_token: pending_invitation.claim_token,
              new_user: false
            }
          )
        end
        new_user = true
        user = User.create(pfm_user: pfm_user)
      end

      if user.reload.reportable_identity.nil?
        user.track_event(event: 'user-created', event_at: user.created_at)
        user.reload
      end
      if global_tracking_id
        duplicate = PfmIdentity.find_by(global_id: global_tracking_id)
        if duplicate && duplicate.id != user.reportable_identity.id
          Reportable::MergeIdentitiesJob.perform_later(
            user_id: user.id, to_merge_id: duplicate.id
          )
        end
      end

      new_device = false
      if duuid
        unless user.device_registrations.exists?(duuid: duuid)
          new_device = true
          user.device_registrations.create(duuid: duuid)
        end
      end

      new_location = false

      {
        user: user,
        token: pfm_user.auth_token,
        needs_beta_listed: false,
        errors: [],
        global_tracking_id: user.global_tracking_id,
        new_user: new_user,
        pending_invitation_token: nil,
        new_device: new_device,
        new_location: new_location
      }
    end
  end
end
