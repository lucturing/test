module Webhooks
  class Triggerer
    attr_reader :webhook_message

    alias wm webhook_message

    delegate :api_client, :message, :data, to: :wm

    def initialize(webhook_message:)
      @webhook_message = webhook_message
    end

    def process
      connection.post do |req|
        req.url '/webhooks/tp'
        req.headers['Content-Type'] = 'application/json'
        req.body = data.to_json
      end
    rescue Faraday::ConnectionFailed
      OpenStruct.new(status: 443, body: {}.to_json)
    end

    def connection
      @connection ||=
        Faraday.new(url: api_client.webhook_url) do |connection|
          connection.adapter Faraday.default_adapter
        end
    end
  end
end
