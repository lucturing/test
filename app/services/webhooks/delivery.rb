module Webhooks
  class Delivery
    attr_reader :webhook_message

    alias wm webhook_message

    delegate :api_client, :message, :data, to: :wm

    def initialize(webhook_message:)
      @webhook_message = webhook_message
    end

    def process
      mark_complete unless api_client.webhook_url
      begin
        connection.post do |req|
          req.url uri.path
          req.headers['Content-Type'] = 'application/json'
          req.body = { message: message, data: data }.to_json
        end
      rescue Faraday::ConnectionFailed
        return true
      ensure
        mark_complete
      end
    end

    def mark_complete
      webhook_message.update(processed_at: Time.now.utc)
    end

    def url_host
      "#{uri.scheme}://#{uri.host}"
    end

    def uri
      @uri ||= URI(api_client.webhook_url)
    end

    def connection
      @connection ||=
        Faraday.new(url: url_host) do |connection|
          connection.adapter Faraday.default_adapter
        end
    end
  end
end
