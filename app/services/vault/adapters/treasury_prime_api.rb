module Vault
  module Adapters
    class TreasuryPrimeApi
      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      POST_READ_TIMEOUT = 15
      GET_TOTAL_TIMEOUT = 12
      POST_TOTAL_TIMEOUT = 25

      # Sometimes it takes the proxy up to 10 seconds to warm up;
      # adding this buffer to help prevent timeouts posting to TP
      PROXY_OPEN_TIMEOUT = OPEN_TIMEOUT + 10
      PROXY_POST_READ_TIMEOUT = POST_READ_TIMEOUT + 10
      PROXY_POST_TOTAL_TIMEOUT = POST_TOTAL_TIMEOUT + 15

      attr_reader :key, :secret, :url, :context

      def initialize(key:, secret:, url:, context:)
        @key = key
        @secret = secret
        @url = url
        @context = context
      end

      def fbo?
        context == Vault::Client::TP_FBO_KEY
      end

      def miser?
        Vault::Client::TP_MISER_KEY
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}"
      end

      def post(
        resource:,
        data: {},
        idempotency_key: nil,
        content_type: 'application/json',
        proxy: false
      )
        ::Vault::Responses::Generic.new(
          (proxy ? proxy_connection : write_connection).post do |req|
            if proxy
              req.headers['Target-Url'] = "#{url}#{format_url(resource)}"
            else
              req.url format_url(resource)
            end
            req.headers['Content-Type'] = content_type
            if idempotency_key
              req.headers['X-Idempotency-Key'] = idempotency_key
            end
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def delete(
        resource:,
        content_type: 'application/json'
      )
        ::Vault::Responses::Generic.new(
          write_connection.delete do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def patch(
        resource:,
        data: {},
        idempotency_key: nil,
        content_type: 'application/json'
      )
        ::Vault::Responses::Generic.new(
          write_connection.patch do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            if idempotency_key
              req.headers['X-Idempotency-Key'] = idempotency_key
            end
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e&.class&.name} : #{e&.message}" }.to_json
          )
        )
      end

      def get(
        resource:,
        data: {},
        idempotency_key: nil,
        content_type: 'application/json'
      )
        ::Vault::Responses::Generic.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            if idempotency_key
              req.headers['X-Idempotency-Key'] = idempotency_key
            end
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError, Faraday::SSLError
        ::Vault::Responses::Generic.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def read_connection
        @read_connection ||=
          Faraday.new(url:) do |connection|
            connection.adapter Faraday.default_adapter
            connection.basic_auth(key, secret)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = GET_READ_TIMEOUT
            connection.options[:timeout] = GET_TOTAL_TIMEOUT
          end
      end

      def write_connection
        @write_connection ||=
          Faraday.new(url:) do |connection|
            connection.adapter Faraday.default_adapter
            connection.basic_auth(key, secret)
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
            connection.basic_auth(key, secret)

            connection.options[:open_timeout] = PROXY_OPEN_TIMEOUT
            connection.options[:read_timeout] = PROXY_POST_READ_TIMEOUT
            connection.options[:timeout] = PROXY_POST_TOTAL_TIMEOUT
          end
      end
    end
  end
end
