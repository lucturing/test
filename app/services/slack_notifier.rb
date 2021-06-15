class SlackNotifier
  class << self
    def enabled?
      ENV.fetch('ENABLE_SLACK', 'false') == 'true'
    end

    def send(message, eng: false, user_activity: false, canary: false)
      return true unless enabled?
      begin
        connection(eng: eng, user_activity: user_activity, canary: canary).post(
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

    def connection(eng: false, user_activity: false, canary: false)
      return canary_connection if canary
      return engineering_connection if eng
      return user_activity_connection if user_activity
      bots_connection
    end

    private

    def user_activity_connection
      Faraday.new(url: ENV.fetch('SLACK_USER_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end

    def bots_connection
      Faraday.new(url: ENV.fetch('SLACK_BOT_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end

    def engineering_connection
      Faraday.new(url: ENV.fetch('SLACK_ENG_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end

    def canary_connection
      Faraday.new(url: ENV.fetch('SLACK_CANARY_WEBHOOK_URL', '')) do |conn|
        conn.adapter Faraday.default_adapter
      end
    end
  end
end
