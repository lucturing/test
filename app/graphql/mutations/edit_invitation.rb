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
            errors: [error_response('user', 'Must be signed in')]
          )
        )
      end

      invitation = current_user.invitations.unclaimed.find_by(id: id)

      unless invitation
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('id', 'Could not be found')]
          )
        )
      end

      if email.present?
        email_validator = Users::EmailValidator.new(email)
        if email_validator.invalid?
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'email',
                  "Sorry, your partner's email #{email_validator.error_message}."
                )
              ]
            )
          )
        end

        if email.downcase == current_user.email.downcase
          log_event(
            name: 'invitation-edit-failed',
            source: 'Mutations::EditInvitation',
            data: {
              errors: [
                error_response(
                  'email',
                  'is the same as the logged in user email'
                )
              ]
            }
          )
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'email',
                  "Your partner's email cannot be your own email address."
                )
              ],
              pending_invitation_token: nil
            )
          )
        end

        inv_exists =
          Invitation.where(email: email).where.not(id: invitation.id).exists?
        user_exists =
          User.where(pfm_user_id: PfmUser.where(email: email).pluck(:id))
            .exists?
        if inv_exists || user_exists
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'email',
                  'Sorry, that email address is already in use.'
                )
              ]
            )
          )
        end

        clean_phone =
          phone_number ? phone_number.gsub(/\D+/, '') : invitation.phone_number
        existing_pfm = PfmUser.find_by(phone_number: clean_phone)

        if existing_pfm && existing_pfm.email != email
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'email',
                  "Doesn't match what we have on file for #{email}."
                )
              ],
              pending_invitation_token: nil
            )
          )
        end
        invitation.update(email: email)
      end

      if phone_number.present?
        clean_number = phone_number.gsub(/\D+/, '')

        if ENV.fetch('SMS_WHITELIST', []).include?(clean_number)
          invitation.update(phone_number: phone_number) if phone_number.present?
        else
          inv_exists =
            Invitation
              .where(phone_number: clean_number)
              .where.not(id: invitation.id)
              .exists?

          existing_pfm = PfmUser.find_by(phone_number: clean_number)
          if inv_exists || (existing_pfm && existing_pfm.user.present?)
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [error_response('phone_number', 'Is already in use')]
              )
            )
          end

          existing_pfm = PfmUser.find_by(email: invitation.email)
          if existing_pfm && existing_pfm.phone_number.present? &&
               existing_pfm.phone_number.to_s.gsub(/\D+/, '') != clean_number
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response(
                    'phone_number',
                    "Doesn't match what we have on file for #{phone_number}."
                  )
                ],
                pending_invitation_token: nil
              )
            )
          end

          invitation.update(phone_number: phone_number)
        end
      end

      user_updater =
        Users::Updater.new(
          user: current_user,
          pending_partner_first_name: pending_partner_first_name,
          pending_partner_last_name: pending_partner_last_name,
          pending_relationship_status: pending_relationship_status
        )
      if user_updater.valid_params?
        user_updater.process
      else
        return(
          OpenStruct.new(
            invitation: nil,
            errors:
              user_updater.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end

      invitation.enqueue_delivery if resend

      OpenStruct.new(invitation: invitation, errors: [])
    end
  end
end
