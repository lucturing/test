module Slack
  class Channel
    attr_reader :url

    def initialize(url:)
      @url = url
    end

    def send(message:, blocks: [], prepend_env: true)
      post(
        body: {
          text: prepared_message(message: message, prepend_env: prepend_env),
          blocks: blocks
        }.to_json
      )
    end

    private

    def post(body:)
      connection.post('', body)
    rescue Exception => e # never let this block things
      true
    end

    def prepared_message(message:, prepend_env: true)
      prepend_env ? "#{message} - *#{ENV['SERVER_ENV'].capitalize}*" : message
    end

    def connection
      @connection ||=
        Faraday.new(url: url) { |conn| conn.adapter Faraday.default_adapter }
    end
  end
end
