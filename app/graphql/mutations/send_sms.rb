module Mutations
  class SendSms < BaseMutation
    description 'Trigger delivery of one of our SMS messages to a phone number'
    argument :message_type, Types::Enum::SmsMessageType, required: true
    argument :object_id,
             ID,
             required: false,
             description:
               'The ID of the object needed for the message type to deliver (optional depending on message type value)'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(message_type:, object_id: nil)
      if message_type == 'ao_invitation_link'
        invitation = Invitation.find_by(id: object_id)
        unless invitation
          return(
            OpenStruct.new(
              ok: false,
              errors: [
                error_response(
                  'object_id',
                  'Sorry, that invitation could not be found or is already claimed.'
                )
              ]
            )
          )
        end
        if Sms::AdditionalOwnerInvitationLink.new(invitation: invitation)
             .deliver
          return OpenStruct.new(ok: true, errors: [])
        else
          return(
            OpenStruct.new(
              ok: false,
              errors:
                error_response(
                  'object_id',
                  'Sorry, we were unable to text the number on file.'
                )
            )
          )
        end
      else
        if message_type == 'applink'
          if object_id
            invitation = Invitation.find_by(id: object_id)
            if invitation.existing_user
              Sms::AppLink.new(user: invitation.existing_user).deliver
            else
              Sms::AppLink.new(user: current_user).deliver
            end
          else
            unless current_user
              return(
                OpenStruct.new(
                  ok: false,
                  errors: [error_response('user', 'must be signed in')]
                )
              )
            end

            Sms::AppLink.new(user: current_user).deliver
          end
        end

        return OpenStruct.new(ok: true, errors: [])
      end
    rescue MissingPhoneNumberError
      return(
        OpenStruct.new(
          ok: false,
          errors: [error_response('user', 'must have a valid phone number')]
        )
      )
    end
  end
end
