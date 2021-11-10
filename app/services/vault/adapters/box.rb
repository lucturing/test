module Vault
  module Adapters
    class Box
      class << self
        def adapter
          @adapter ||=
            new(
              url: ENV.fetch('BOX_URL'),
              client_id: ENV.fetch('BOX_CLIENT_ID'),
              secret: ENV.fetch('BOX_CLIENT_SECRET'),
              token: ENV.fetch('BOX_TOKEN')
            )
        end
      end

      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      GET_TOTAL_TIMEOUT = 12
      POST_READ_TIMEOUT = 15
      POST_TOTAL_TIMEOUT = 25

      attr_reader :client_id, :secret, :url, :context, :token
      def initialize(url:, client_id: nil, secret: nil, token: nil)
        @client_id = client_id
        @secret = secret
        @url = url
        @token = token
        @context = context
      end

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}"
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
            connection.request :authorization, 'Bearer', token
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
            connection.request :authorization, 'Bearer', token
            connection.options[:open_timeout] = OPEN_TIMEOUT
            connection.options[:read_timeout] = POST_READ_TIMEOUT
            connection.options[:timeout] = POST_TOTAL_TIMEOUT
          end
      end
    end
  end
end
