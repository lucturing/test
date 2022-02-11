module Vault
  module Adapters
    class SardineApi
      class << self
        def adapter
          @adapter ||=
            new(
              url: ENV.fetch('SARDINE_URL'),
              client_id: ENV.fetch('SARDINE_CLIENT_ID'),
              secret: ENV.fetch('SARDINE_SECRET_KEY')
            )
        end
      end

      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      GET_TOTAL_TIMEOUT = 12
      POST_READ_TIMEOUT = 20
      POST_TOTAL_TIMEOUT = 30

      # Sometimes it takes the proxy up to 10 seconds to warm up;
      # adding this buffer to help prevent timeouts posting to TP
      PROXY_OPEN_TIMEOUT = OPEN_TIMEOUT + 10
      PROXY_POST_READ_TIMEOUT = POST_READ_TIMEOUT + 10
      PROXY_POST_TOTAL_TIMEOUT = POST_TOTAL_TIMEOUT + 15

      attr_reader :client_id, :secret, :url, :context
      def initialize(client_id:, secret:, url:)
        @client_id = client_id
        @secret = secret
        @url = url
        @context = context
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}"
      end

      def post_via_proxy(
        resource:,
        data: {},
        content_type: 'application/json',
        proxy: false
      )
        ::Vault::Responses::Sardine.new(
          proxy_connection.post do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Sardine.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def post(
        resource:,
        data: {},
        content_type: 'application/json',
        proxy: false
      )
        ::Vault::Responses::Sardine.new(
          write_connection.post do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::Sardine.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def get(resource:, data: {}, content_type: 'application/json')
        ::Vault::Responses::Sardine.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::Sardine.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def read_connection
        @read_connection ||=
          Faraday.new(url: url) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.basic_auth(client_id, secret)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = GET_READ_TIMEOUT
            connection.options[:timeout] = GET_TOTAL_TIMEOUT
          end
      end

      def write_connection
        @write_connection ||=
          Faraday.new(url: url) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.basic_auth(client_id, secret)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT

            # Sardine's APIs de-dupe incoming data
            connection.request(
              :retry,
              { methods: %i[post], exceptions: [Faraday::TimeoutError] }
            )
          end
      end

      def proxy_connection
        @proxy_connection ||=
          Faraday.new(
            url: url,
            proxy: ENV.fetch('TOKEN_ID_PROXY'),
            headers: {
              'Strac-Authorization' =>
                "#{ENV.fetch('TOKEN_ID_USER')}:#{ENV.fetch('TOKEN_ID_PASS')}"
            },
            ssl: {
              ca_file: "#{Rails.root}/config/token_id_cert.pem"
            }
          ) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.basic_auth(client_id, secret)
            connection.options[:open_timeout] = PROXY_OPEN_TIMEOUT
            connection.options[:read_timeout] = PROXY_POST_READ_TIMEOUT
            connection.options[:timeout] = PROXY_POST_TOTAL_TIMEOUT

            # Sardine's APIs de-dupe incoming data
            connection.request(
              :retry,
              { methods: %i[post], exceptions: [Faraday::TimeoutError] }
            )
          end
      end
    end
  end
end
