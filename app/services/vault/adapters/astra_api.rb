module Vault
  module Adapters
    class AstraApi
      class << self
        def adapter
          @adapter ||= new
        end
      end

      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      GET_TOTAL_TIMEOUT = 12
      POST_READ_TIMEOUT = 20
      POST_TOTAL_TIMEOUT = 30

      # Sometimes it takes the proxy up to 10 seconds to warm up;
      # adding this buffer to help prevent timeouts posting to the proxy
      PROXY_OPEN_TIMEOUT = OPEN_TIMEOUT + 10
      PROXY_POST_READ_TIMEOUT = POST_READ_TIMEOUT + 10
      PROXY_POST_TOTAL_TIMEOUT = POST_TOTAL_TIMEOUT + 15

      def url
        ENV.fetch('ASTRA_API_URL')
      end

      def secure_url
        ENV.fetch('ASTRA_SECURE_API_URL')
      end

      def client_id
        ENV.fetch('ASTRA_CLIENT_ID')
      end

      def client_secret
        ENV.fetch('ASTRA_CLIENT_SECRET')
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}".gsub(/\/{2,}/, '/')
      end

      def basic_auth_header
        "Basic #{Base64.strict_encode64("#{client_id}:#{client_secret}")}"
      end

      def post(
        resource:,
        data: {},
        headers: {},
        content_type: 'application/json',
        proxy: false,
        user_header_token: nil,
        secure: false
      )
        ::Vault::Responses::Generic.new(
          (proxy ? proxy_connection : write_connection(secure: secure))
            .post do |req|
            if proxy
              req.headers['Target-Url'] =
                "#{secure ? secure_url : url}#{format_url(resource)}"
            else
              req.url format_url(resource)
            end

            req.headers['Content-Type'] = content_type
            headers.each { |k, v| req.headers[k] = v }
            if user_header_token.present?
              req.headers['authorization'] = "Bearer #{user_header_token}"
            else
              req.headers['Authorization'] = basic_auth_header
            end
            if content_type == 'application/x-www-form-urlencoded'
              req.body = URI.encode_www_form(data)
            else
              req.body = data.to_json if data.keys.any?
            end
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
        data: {},
        headers: {},
        content_type: 'application/json',
        proxy: false,
        user_header_token: nil,
        secure: false
      )
        ::Vault::Responses::Generic.new(
          (proxy ? proxy_connection : write_connection(secure: secure))
            .delete do |req|
            if proxy
              req.headers['Target-Url'] =
                "#{secure ? secure_url : url}#{format_url(resource)}"
            else
              req.url format_url(resource)
            end

            req.headers['Content-Type'] = content_type
            headers.each { |k, v| req.headers[k] = v }
            if user_header_token.present?
              req.headers['authorization'] = "Bearer #{user_header_token}"
            else
              req.headers['Authorization'] = basic_auth_header
            end
            if content_type == 'application/x-www-form-urlencoded'
              req.body = URI.encode_www_form(data)
            else
              req.body = data.to_json if data.keys.any?
            end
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

      def get(
        resource:,
        data: {},
        content_type: 'application/json',
        user_header_token: nil,
        secure: false
      )
        ::Vault::Responses::Generic.new(
          read_connection(secure: secure).get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.headers['accept'] = content_type
            if user_header_token.present?
              req.headers['authorization'] = "Bearer #{user_header_token}"
            else
              req.headers['Authorization'] = basic_auth_header
            end

            req.body = data.to_json if data.keys.any?
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::Generic.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def read_connection(secure: false)
        @read_connection ||=
          Faraday.new(url: secure ? secure_url : url) do |connection|
            if ENV['SERVER_ENV'] != 'production'
              connection.response :logger, nil, { headers: true, bodies: true }
            end
            connection.adapter Faraday.default_adapter
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = GET_READ_TIMEOUT
            connection.options[:timeout] = GET_TOTAL_TIMEOUT
          end
      end

      def write_connection(secure: false)
        @write_connection ||=
          Faraday.new(url: secure ? secure_url : url) do |connection|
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
