module Mutations
  class SendSms < BaseMutation
    description 'Trigger delivery of one of our SMS messages to a phone number'
    argument :message_type, Types::Enum::SmsMessageType, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(message_type:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      Sms::AppLink.new(user: current_user).deliver if message_type == 'applink'

      return OpenStruct.new(ok: true, errors: [])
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
