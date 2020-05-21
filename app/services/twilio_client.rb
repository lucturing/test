class TwilioClient
  SID = ENV.fetch('TWILIO_SID')
  TOKEN = ENV.fetch('TWILIO_TOKEN')
  FROM = ENV.fetch('TWILIO_SENDER')

  class << self

    def send(to:, message: nil, media_url: nil)
      return false if should_whitelist? && !whitelist_cleared(to)

      send_params = {
        from: FROM,
        to: to
      }
      send_params[:body] = message if message
      send_params[:media_url] = media_url if media_url
      client.api.account.messages.create(send_params)
    rescue Twilio::REST::RestError => e
      return false
    end

    def client
      @client ||= Twilio::REST::Client.new SID, TOKEN
    end

    def should_whitelist?
      ENV['SERVER_ENV'] != 'production'
    end

    # defaults to an empty whitelist in case ENV isnt set
    def whitelist_cleared(to)
      ENV.fetch('SMS_WHITELIST', '').split(',').include? to
    end
  end
end
