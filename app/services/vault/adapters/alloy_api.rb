module Vault
  module Adapters
    class AlloyApi
      class << self
        def adapter
          @adapter ||= new(url: ENV.fetch('ALLOY_URL'))
        end
      end

      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      GET_TOTAL_TIMEOUT = 12
      POST_READ_TIMEOUT = 20
      POST_TOTAL_TIMEOUT = 30

      # Sometimes it takes the proxy up to 10 seconds to warm up;
      # adding this buffer to help prevent timeouts posting to Alloy
      PROXY_OPEN_TIMEOUT = OPEN_TIMEOUT + 10
      PROXY_POST_READ_TIMEOUT = POST_READ_TIMEOUT + 10
      PROXY_POST_TOTAL_TIMEOUT = POST_TOTAL_TIMEOUT + 15

      attr_reader :url

      def initialize(url:)
        @url = url
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}".gsub(%r{/{2,}}, '/')
      end

      def post(
        resource:,
        username:, password:, data: {},
        headers: {},
        content_type: 'application/json',
        proxy: false
      )
        ::Vault::Responses::Alloy.new(
          (proxy ? proxy_connection : write_connection).post do |req|
            if proxy
              req.headers['Target-Url'] = "#{url}#{format_url(resource)}"
            else
              req.url format_url(resource)
            end

            req.headers['Content-Type'] = content_type
            headers.each { |k, v| req.headers[k] = v }
            req.headers['Authorization'] =
              "Basic #{Base64.strict_encode64("#{username}:#{password}")}"
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Alloy.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def patch(
        resource:,
        username:, password:, data: {},
        content_type: 'application/json'
      )
        ::Vault::Responses::Alloy.new(
          write_connection.patch do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.headers['Authorization'] =
              "Basic #{Base64.strict_encode64("#{username}:#{password}")}"
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::Alloy.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def get(
        resource:,
        username:, password:, data: {},
        content_type: 'application/json'
      )
        ::Vault::Responses::Alloy.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.headers['Authorization'] =
              "Basic #{Base64.strict_encode64("#{username}:#{password}")}"
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::Alloy.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def read_connection
        @read_connection ||=
          Faraday.new(url:) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = GET_READ_TIMEOUT
            connection.options[:timeout] = GET_TOTAL_TIMEOUT
          end
      end

      def write_connection
        @write_connection ||=
          Faraday.new(url:) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT
          end
      end

      def proxy_connection
        @proxy_connection ||=
          Faraday.new(
            url: ENV.fetch('TOKEN_ID_PROXY_ENDPOINT'),
            headers: {
              'X-Api-Key' => ENV.fetch('TOKEN_ID_PASS')
            }
          ) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter

            connection.options[:open_timeout] = PROXY_OPEN_TIMEOUT
            connection.options[:read_timeout] = PROXY_POST_READ_TIMEOUT
            connection.options[:timeout] = PROXY_POST_TOTAL_TIMEOUT
          end
      end
    end
  end
end
