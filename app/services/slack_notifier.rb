class SlackNotifier
  class << self
    def enabled?
      ENV.fetch('ENABLE_SLACK', 'false') == 'true'
    end

    def send(message, channel: nil, eng: false, user_activity: false)
      return true unless enabled?
      begin
        connection(eng: eng, user_activity: user_activity, channel: nil).post(
          '',
          {
            text:
              prepared_message(message: message, prepend_env: !user_activity)
          }.to_json
        )
      rescue Exception => e # never let this block things
        true
      end
    end

    def prepared_message(message:, prepend_env: true)
      prepend_env ? "#{message} - *#{ENV['SERVER_ENV'].capitalize}*" : message
    end

    def connection(eng: false, user_activity: false, channel: nil)
      if channel
        case channel
        when :eng
          return engineering_connection
        when :user_activity
          return user_activity_connection
        when :cx
          return cx_connection
        end
      else
        return canary_connection if canary
        return engineering_connection if eng
        return user_activity_connection if user_activity
        cx_connection
      end
    end

    private

    def user_activity_connection
      Faraday.new(url: ENV.fetch('SLACK_USER_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end

    def cx_connection
      Faraday.new(url: ENV.fetch('SLACK_BOT_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end

    def engineering_connection
      Faraday.new(url: ENV.fetch('SLACK_ENG_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end
  end
end
