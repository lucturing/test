class SlackNotifier
  class << self
    def enabled?
      ENV.fetch('ENABLE_SLACK', 'false') == 'true'
    end

    def send(message, eng: false)
      return true unless enabled?
      begin
        connection(eng: eng).post('', payload(message: message))
      rescue Exception => e
        true # never let this block things
      end
    end

    def payload(message:)
      { text: prepared_message(message: message) }.to_json
    end

    def prepared_message(message:)
      "*Fi [#{ENV['SERVER_ENV']}]* #{message} #{Time.now.utc}"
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
