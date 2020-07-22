class SlackNotifier
  class << self
    def enabled?
      ENV.fetch('ENABLE_SLACK', 'false') == 'true'
    end

    def send(message, eng: false)
      return true unless enabled?
      begin
        connection(eng: eng).post('', payload(message: message))
      rescue Exception => e # never let this block things
        true
      end
    end

    def payload(message:)
      { text: prepared_message(message: message) }.to_json
    end

    def prepared_message(message:)
      "#{message} #{
        Time.now.utc.in_time_zone('Eastern Time (US & Canada)').strftime(
          '%B %d %I:%M%P'
        )
      } - *#{ENV['SERVER_ENV'].capitalize}*"
    end

    def connection(eng: false)
      return engineering_connection if eng
      bots_connection
    end

    private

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
  end
end
