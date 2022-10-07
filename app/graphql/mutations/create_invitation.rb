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

      if current_user.partner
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

      if pending_partner_first_name &&
           pending_partner_first_name.to_s.match(/\d/).present?
        return(
          OpenStruct.new(
            invitation: nil,
            pending_invitation_token: nil,
            errors: [
              error_response(
                'first_name',
                'Sorry, we only allow letters, apostrophes or dashes in your first name.'
              )
            ]
          )
        )
      end

      if pending_partner_last_name &&
           pending_partner_last_name.to_s.match(/\d/).present?
        return(
          OpenStruct.new(
            invitation: nil,
            pending_invitation_token: nil,
            errors: [
              error_response(
                'last_name',
                'Sorry, we only allow letters, apostrophes or dashes in your last name.'
              )
            ]
          )
        )
      end

      if phone_number.empty?
        log_event(
          name: 'invitation-creation-failed',
          source: 'Mutations::CreateInvitation',
          data: {
            errors: [error_response('phone_number', 'Is invalid')]
          }
        )
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('phone_number', 'Is invalid')],
            pending_invitation_token: nil
          )
        )
      end

      if email.empty? || !Devise.email_regexp.match?(email)
        log_event(
          name: 'invitation-creation-failed',
          source: 'Mutations::CreateInvitation',
          data: {
            errors: [error_response('email', 'Is invalid')]
          }
        )
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [error_response('email', 'Is invalid')],
            pending_invitation_token: nil
          )
        )
      end

      if email.downcase == current_user.email.downcase
        log_event(
          name: 'invitation-creation-failed',
          source: 'Mutations::CreateInvitation',
          data: {
            errors: [
              error_response('email', 'is the same as the logged in user email')
            ]
          }
        )
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [
              error_response('email', 'Cannot be your own email address')
            ],
            pending_invitation_token: nil
          )
        )
      end

      invitation = nil
      if current_user.invitations.unclaimed.empty?
        clean_number = phone_number.gsub(/\D+/, '')
        existing_pfm = PfmUser.find_by(email: email)
        if existing_pfm && existing_pfm.phone_number.present?
          if existing_pfm.phone_number.to_s.gsub(/\D+/, '') != clean_number
            log_event(
              name: 'invitation-creation-failed',
              source: 'Mutations::CreateInvitation',
              data: {
                errors: [
                  error_response('phone_number', 'doesnt match for email')
                ]
              }
            )
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response(
                    'phone_number',
                    "Doesn't match what we have on file for #{email}."
                  )
                ],
                pending_invitation_token: nil
              )
            )
          end
        end

        existing_pfm = PfmUser.find_by(phone_number: clean_number)
        if existing_pfm && existing_pfm.email != email
          log_event(
            name: 'invitation-creation-failed',
            source: 'Mutations::CreateInvitation',
            data: {
              errors: [error_response('email', 'doesnt match for phone number')]
            }
          )
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [
                error_response(
                  'email',
                  "Doesn't match what we have on file for #{phone_number}."
                )
              ],
              pending_invitation_token: nil
            )
          )
        end

        if Invitation.exists?(email: email)
          log_event(
            name: 'invitation-creation-failed',
            source: 'Mutations::CreateInvitation',
            data: {
              errors: [error_response('email', 'has been previously invited')]
            }
          )
          return(
            OpenStruct.new(
              invitation: nil,
              errors: [error_response('email', 'Has been previously invited')],
              pending_invitation_token: nil
            )
          )
        end

        unless ENV.fetch('SMS_WHITELIST', []).include?(clean_number)
          if Invitation.exists?(phone_number: phone_number)
            log_event(
              name: 'invitation-creation-failed',
              source: 'Mutations::CreateInvitation',
              data: {
                errors: [
                  error_response('phone_number', 'Has already been used')
                ]
              }
            )
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response('phone_number', 'Has already been used')
                ],
                pending_invitation_token: nil
              )
            )
          end
        end
      else
        # current user already has an invitation
        if Invitation
             .where.not(id: current_user.invitations.unclaimed.pluck(:id))
             .where(email: email)
             .present?
          return(
            log_event(
              name: 'invitation-creation-failed',
              source: 'Mutations::CreateInvitation',
              data: {
                errors: [error_response('email', 'Has been previously invited')]
              }
            )
            OpenStruct.new(
              invitation: nil,
              errors: [error_response('email', 'Has been previously invited')],
              pending_invitation_token: nil
            )
          )
        end

        unless ENV
                 .fetch('SMS_WHITELIST', [])
                 .include?(phone_number.gsub(/\D+/, ''))
          if Invitation
               .where.not(id: current_user.invitations.unclaimed.pluck(:id))
               .where(phone_number: phone_number)
               .present?
            log_event(
              name: 'invitation-creation-failed',
              source: 'Mutations::CreateInvitation',
              data: {
                errors: [
                  error_response('phone_number', 'Has already been used')
                ]
              }
            )
            return(
              OpenStruct.new(
                invitation: nil,
                errors: [
                  error_response('phone_number', 'Has already been used')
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
          log_event(
            name: 'invitation-creation-failed',
            source: 'Mutations::CreateInvitation',
            data: {
              errors: [
                error_response(
                  'pending_invite',
                  'current_user has pending invite but phone doesnt match'
                )
              ]
            }
          )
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
          pending_partner_first_name: convert_quotes(pending_partner_first_name)
        )
      end
      if pending_partner_last_name.present?
        current_user.update(
          pending_partner_last_name: convert_quotes(pending_partner_last_name)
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
            sender: current_user,
            email: email,
            phone_number: phone_number
          )
      end

      if invitation.persisted?
        log_event(
          name: 'invitation-created',
          source: 'Mutations::CreateInvitation',
          data: {
            id: invitation.id
          }
        )
        Analytics::Branch.track_custom(
          global_id: current_user.global_id,
          event: 'P2_Invited',
          ip:
            current_user
              .analytics_events
              .where.not(ip_address: nil)
              .last
              &.ip_address
        )
        Analytics::Facebook.new.log_event(
          event_name: 'P2_Invited',
          user: current_user
        )
        Analytics::Ga.new.log_event(
          event_name: 'P2_Invited',
          user: current_user
        )
        AsyncClientEvent.create(
          user: current_user,
          name: 'P2_Invited',
          target: 'firebase'
        )
        OpenStruct.new(
          invitation: invitation,
          errors: [],
          pending_invitation_token: nil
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
