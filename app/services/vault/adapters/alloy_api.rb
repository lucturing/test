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

      attr_reader :url
      def initialize(url:)
        @url = url
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}".gsub(/\/{2,}/, '/')
      end

      def post(
        resource:,
        data: {},
        username:,
        password:,
        headers: {},
        content_type: 'application/json'
      )
        ::Vault::Responses::Generic.new(
          write_connection.post do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            headers.each { |k, v| req.headers[k] = v }
            req.headers['Authorization'] =
              "Basic #{Base64.strict_encode64("#{username}:#{password}")}"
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

      def get(resource:, data: {}, content_type: 'application/json')
        ::Vault::Responses::Generic.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
            req.body = data.to_json
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::Generic.new(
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
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT
          end
      end
    end
  end
end
