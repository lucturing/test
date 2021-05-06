module Sms
  class TwoFactorCode
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def deliver
      unless user.phone_number.present?
        raise MissingPhoneNumberError.new(
                'User must have a phone number associated with their PFM identity'
              )
      end

      SmsLog.create(
        recipient: user, phone_number: user.phone_number, message: body
      )
      TwilioClient.send(to: user.phone_number, message: body)
    end

    def body
      "Hey friend! Your top-secret Zeta two-factor code is #{
        user.two_factor_code
      }."
    end
  end
end
