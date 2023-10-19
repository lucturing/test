module Vault
  module Adapters
    class AprilPartnerApi
      class << self
        def adapter
          @adapter ||=
            new(
              url: ENV.fetch('APRIL_URL'),
              partner_id: ENV.fetch('APRIL_PARTNER_ID'),
              secret_key: ENV.fetch('APRIL_SECRET_KEY')
            )
        end
      end

      OPEN_TIMEOUT = 4
      GET_READ_TIMEOUT = 12
      GET_TOTAL_TIMEOUT = 12
      POST_READ_TIMEOUT = 20
      POST_TOTAL_TIMEOUT = 30

      attr_reader :url, :partner_id, :secret_key
      def initialize(url:, partner_id:, secret_key:)
        @url = url
        @partner_id = partner_id
        @secret_key = secret_key
      end

      def post(resource:, content_type: 'application/json', data: {})
        r =
          ::Vault::Responses::April.new(
            write_connection.post do |req|
              req.headers['Authorization'] = "Bearer #{get_token}"
              req.url format_url(resource)
              req.headers['Content-Type'] = content_type
              req.body = data.to_json
            end
          )
        if r.status == 403 || r.status == 443
          Rails.cache.delete('april-partner-jwt')
          r =
            ::Vault::Responses::April.new(
              write_connection.post do |req|
                req.headers['Authorization'] = "Bearer #{get_token}"
                req.url format_url(resource)
                req.headers['Content-Type'] = content_type
                req.body = data.to_json
              end
            )
        else
          r
        end
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
        ::Vault::Responses::April.new(
          OpenStruct.new(
            status: 443,
            body: { error: "#{e.class.name} : #{e.message}" }.to_json
          )
        )
      end

      def get(resource:, content_type: 'application/json', data: {})
        ::Vault::Responses::April.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Authorization'] = "Bearer #{get_token}"
            req.headers['Content-Type'] = content_type
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::April.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      ######################
      ##  PARTNER TOKEN   ##
      ######################

      def get_token
        # token is good for 2 hours
        Rails
          .cache
          .fetch('april-partner-jwt', expires_in: 20.minutes) do
            token_response&.data&.partnerAccessToken
          end
      end

      def token_response
        ::Vault::Responses::April.new(
          write_connection.post do |req|
            req.url format_url('/v2/authentication/partner/authorize')
            req.headers['Content-Type'] = 'application/json'
            req.body = {
              partnerId: partner_id,
              partnerSecret: secret_key
            }.to_json
          end
        )
      end

      ######################
      ##      UTILITY     ##
      ######################

      def format_url(path)
        "#{path[0] == '/' ? path : "/#{path}"}"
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
