module Heimdall
  class Client
    OPEN_TIMEOUT = 4
    READ_TIMEOUT = 12
    TOTAL_TIMEOUT = 12
    class << self
      def config
        @config ||=
          OpenStruct.new(
            url: ENV['HEIMDALL_API_URL'],
            key: ENV['HEIMDALL_API_KEY'],
            secret: ENV['HEIMDALL_API_SECRET']
          )
      end

      def client
        @client ||=
          Faraday.new(url: config.url) do |connection|
            connection.adapter Faraday.default_adapter
            connection.basic_auth(config.key, config.secret)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = READ_TIMEOUT
            connection.options[:timeout] = TOTAL_TIMEOUT
          end
      end

      def get(resource:, data: {})
        Response.new(
          client.get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = 'application/json'
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError, Faraday::SSLError
        Response.new(OpenStruct.new(status: 443, body: {}.to_json))
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}"
      end

      def post(resource:, data: {})
        Response.new(
          client.post do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = 'application/json'
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        Response.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def patch(resource:, data: {})
        Response.new(
          client.patch do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = 'application/json'
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        Response.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e&.class.name} : #{e&.message}" }.to_json
          )
        )
      end

      def delete(resource:, data: {})
        Response.new(
          client.delete do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = 'application/json'
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        Response.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e&.class.name} : #{e&.message}" }.to_json
          )
        )
      end
    end
  end
end
