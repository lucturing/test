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
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if message_type == 'ao_invitation_link'
        invitation = Invitation.find_by(id: invitation_id)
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
        Sms::AdditionalOwnerInvitationLink.new(
          invitation: invitation,
          user: current_user
        ).deliver
      else
        if message_type == 'applink'
          Sms::AppLink.new(user: current_user).deliver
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
