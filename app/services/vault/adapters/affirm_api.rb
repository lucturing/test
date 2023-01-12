module Vault
  module Adapters
    class AffirmApi
      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      POST_READ_TIMEOUT = 15
      GET_TOTAL_TIMEOUT = 12
      POST_TOTAL_TIMEOUT = 25

      class << self
        def adapter
          @adapter ||=
            new(
              username: ENV.fetch('AFFIRM_PUBLIC_KEY'),
              password: ENV.fetch('AFFIRM_PRIVATE_KEY'),
              url: ENV.fetch('AFFIRM_API_URL')
            )
        end
      end

      attr_reader :username, :password, :url
      def initialize(username:, password:, url:)
        @username = username
        @password = password
        @url = url
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}".gsub(/\/{2,}/, '/')
      end

      def post(resource:, data: {}, content_type: 'application/json')
        ::Vault::Responses::Generic.new(
          write_connection.post do |req|
            req.url format_url(resource)
            req.headers['Content-Type'] = content_type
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
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError, Faraday::SSLError
        ::Vault::Responses::Generic.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def read_connection
        @read_connection ||=
          Faraday.new(url: url) do |connection|
            connection.adapter Faraday.default_adapter
            connection.basic_auth(username, password)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = GET_READ_TIMEOUT
            connection.options[:timeout] = GET_TOTAL_TIMEOUT
          end
      end

      def write_connection
        @write_connection ||=
          Faraday.new(url: url) do |connection|
            connection.adapter Faraday.default_adapter
            connection.basic_auth(username, password)
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT
          end
      end
    end
  end
end
