module Treasury
  class UptimeDetector
    RESOURCE = '/account'
    FEATURE = 'tp_uptime'

    RESCUABLE = [
      Faraday::ConnectionFailed,
      Faraday::TimeoutError,
      OfflineDetectedError
    ]

    def self.online?
      SystemFeature.get(feature: FEATURE)&.value == 'up'
    end

    def self.url
      Treasury::Client.new.format_url(
        "#{RESOURCE}/#{::Account.not_demo.where.not(tp_id: nil).last.tp_id}"
      )
    end

    def self.check
      r =
        connection.get do |req|
          req.url url
          req.headers['Content-Type'] = 'application/json'
        end
      raise OfflineDetectedError.new if r.status == 503
      if !online?
        SlackNotifier.send(
          '*RESOLVED:* Treasury Prime API is UP',
          eng: ENV['SERVER_ENV'] != 'production'
        )
      end
      SystemFeature.set(feature: FEATURE, value: 'up')
      return 'up'
    rescue *RESCUABLE
      # try a second time just in case
      begin
        connection.get do |req|
          req.url url
          req.headers['Content-Type'] = 'application/json'
        end
      rescue StandardError
        if online?
          SlackNotifier.send(
            '*DOWN*: Treasury Prime API is DOWN',
            eng: ENV['SERVER_ENV'] != 'production'
          )
        end
        SystemFeature.set(feature: FEATURE, value: 'down')
        return 'down'
      end
    end

    def self.connection
      Faraday.new(url: Treasury::Client.new.api_url) do |connection|
        connection.adapter Faraday.default_adapter
        connection.basic_auth(
          ENV.fetch('TP_API_KEY'),
          ENV.fetch('TP_API_SECRET')
        )
        connection.options[:open_timeout] = 5
        connection.options[:timeout] = 10
      end
    end
  end
end
