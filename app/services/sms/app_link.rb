module Sms
  class AppLink
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def deliver
      unless user.phone_number.present?
        raise MissingPhoneNumberError.new('User must have a phone number associated with their PFM identity')
      end

      SmsLog.create(recipient: user, phone_number: user.phone_number, message: body)
      TwilioClient.send(
        to: user.phone_number,
        message: body
      )
    end

    def body
      "#{user.first_name}, your financial life just got easier. Here's a link to download the Zeta Card app. #{app_store_link}"
    end

    def app_store_link
      "https://#{ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'}.askzeta.com/appstore"
    end
  end
end