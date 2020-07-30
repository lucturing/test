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
            errors: [error_response('user', 'must be signed in')],
            pending_invitation_token: nil
          )
        )
      end

      if current_user.partner
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('user', 'already has a partner')],
            pending_invitation_token: nil
          )
        )
      end

      if phone_number.empty?
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('phone_number', 'is invalid')],
            pending_invitation_token: nil
          )
        )
      end

      if email.empty? || !Devise.email_regexp.match?(email)
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('email', 'is invalid')],
            pending_invitation_token: nil
          )
        )
      end

      invitation = nil
      if current_user.invitations.unclaimed.empty?
        if Invitation.exists?(email: email)
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [error_response('email', 'has been previously invited')],
              pending_invitation_token: nil
            )
          )
        end

        unless ENV.fetch('SMS_WHITELIST', []).include?(
                 phone_number.gsub(/\D+/, '')
               )
          if Invitation.exists?(phone_number: phone_number)
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response('phone_number', 'has already been used')
                ],
                pending_invitation_token: nil
              )
            )
          end
        end
      else
        # current user already has an invitation
        if Invitation.where.not(
             id: current_user.invitations.unclaimed.pluck(:id)
           ).where(email: email).present?
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [error_response('email', 'has been previously invited')],
              pending_invitation_token: nil
            )
          )
        end

        unless ENV.fetch('SMS_WHITELIST', []).include?(
                 phone_number.gsub(/\D+/, '')
               )
          if Invitation.where.not(
               id: current_user.invitations.unclaimed.pluck(:id)
             ).where(phone_number: phone_number).present?
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response('phone_number', 'has already been used')
                ],
                pending_invitation_token: nil
              )
            )
          end
        end

        invitation = current_user.invitations.unclaimed.last
        invitation.update(email: email, phone_number: phone_number)
      end

      existing_invite_for_me = Invitation.find_by(email: current_user.email)
      if existing_invite_for_me
        if existing_invite_for_me.phone_number !=
             current_user.phone_number.gsub(/[^0-9]/, '')
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'pending_invite',
                  'currentUser has pending invite but phone doesnt match'
                )
              ],
              pending_invitation_token: nil
            )
          )
        else
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [],
              pending_invitation_token: existing_invite_for_me.claim_token
            )
          )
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

      unless invitation
        invitation =
          Invitation.create(
            sender: current_user, email: email, phone_number: phone_number
          )
      end

      if invitation.persisted?
        OpenStruct.new(
          invitation: invitation, errors: [], pending_invitation_token: nil
        )
      else
        OpenStruct.new(
          invitation: nil,
          errors: model_errors(invitation),
          pending_invitation_token: nil
        )
      end
    end
  end
end
