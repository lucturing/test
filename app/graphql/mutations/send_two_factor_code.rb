module Mutations
  class SendTwoFactorCode < BaseMutation
    description 'Sends a two-factor auth code to a user to verify their identity before sign-in'

    argument :delivery_method, Types::Enum::DeliveryMethodType, required: true
    argument :user_id, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    def resolve(user_id:, delivery_method:)
      user = User.find_by(id: user_id)

      if user.blank?
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'could not be found')]
          )
        )
      end

      user.regenerate_two_factor_code

      case delivery_method
      when 'email'
        UserMailer.two_factor_code(user: user).deliver
        return OpenStruct.new(ok: true, errors: [])
      when 'sms'
        if Sms::TwoFactorCode.new(user: user).deliver
          return OpenStruct.new(ok: true, errors: [])
        else
          OpenStruct.new(
            ok: false,
            errors: [error_response('two_factor_code', 'could not send code')]
          )
        end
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
