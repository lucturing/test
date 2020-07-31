module Mutations
  class EditInvitation < BaseMutation
    description "Creates an invitation for a user's partner"

    argument :id, ID, required: true
    argument :email, String, required: false
    argument :phone_number, String, required: false
    argument :resend, Boolean, required: false

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false
    argument :pending_relationship_status, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      id:,
      email: nil,
      phone_number: nil,
      pending_partner_first_name: nil,
      pending_partner_last_name: nil,
      pending_relationship_status: nil,
      resend: false
    )
      unless current_user
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      invitation = current_user.invitations.unclaimed.find_by(id: id)

      unless invitation
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if email.present?
        inv_exists =
          Invitation.where(email: email).where.not(id: invitation.id).exists?
        user_exists =
          User.where(pfm_user_id: PfmUser.where(email: email).pluck(:id))
            .exists?
        if inv_exists || user_exists
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [error_response('email', 'is already in use')]
            )
          )
        end

        unless Devise.email_regexp.match?(email)
          return(
            OpenStruct.new(
              invitation: nil, errors: [error_response('email', 'is invalid')]
            )
          )
        end

        invitation.update(email: email) if email.present?
      end

      if phone_number.present?
        clean_number = phone_number.gsub(/\D+/, '')

        if ENV.fetch('SMS_WHITELIST', []).include?(clean_number)
          invitation.update(phone_number: phone_number) if phone_number.present?
        else
          inv_exists =
            Invitation.where(phone_number: clean_number).where.not(
              id: invitation.id
            ).exists?
          user_exists =
            User.where(
              pfm_user_id: PfmUser.where(phone_number: clean_number).pluck(:id)
            ).exists?
          if inv_exists || user_exists
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [error_response('phone_number', 'is already in use')]
              )
            )
          end
          invitation.update(phone_number: phone_number) if phone_number.present?
        end
      end

      if pending_partner_first_name.present?
        current_user.update(
          pending_partner_first_name: pending_partner_first_name
        )
      end
      if pending_partner_last_name.present?
        current_user.update(
          pending_partner_last_name: pending_partner_last_name
        )
      end
      if pending_relationship_status.present?
        current_user.update(
          pending_relationship_status: pending_relationship_status
        )
      end

      invitation.enqueue_delivery if resend

      OpenStruct.new(invitation: invitation, errors: [])
    end
  end
end
