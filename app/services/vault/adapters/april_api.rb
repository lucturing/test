module Vault
  module Adapters
    class AprilApi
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
      APPLICATION_TYPE = 'FILING'

      attr_reader :url, :partner_id, :secret_key
      def initialize(url:, partner_id:, secret_key:)
        @url = url
        @partner_id = partner_id
        @secret_key = secret_key
      end

      def post(
        resource:,
        content_type: 'application/json',
        auth_required: true,
        user:,
        application_type: 'FILING'
      )
        r =
          ::Vault::Responses::April.new(
            write_connection.post do |req|
              if auth_required
                req.headers['Authorization'] = "Bearer #{get_token(user: user)}"
              end
              req.url format_url(resource)
              req.headers['Content-Type'] = content_type
              req.body = { application_type: application_type }.to_json
            end
          )
        if r.status == 403 || r.status == 443
          Rails.cache.delete("april-jwt-#{user.id}")
          r =
            ::Vault::Responses::April.new(
              write_connection.post do |req|
                if auth_required
                  req.headers['Authorization'] =
                    "Bearer #{get_token(user: user)}"
                end
                req.url format_url(resource)
                req.headers['Content-Type'] = content_type
                req.body = { application_type: application_type }.to_json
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

      def get(resource:, content_type: 'application/json', user:)
        ::Vault::Responses::April.new(
          read_connection.get do |req|
            req.url format_url(resource)
            req.headers['Authorization'] = "Bearer #{get_token(user: user)}"
            req.headers['Content-Type'] = content_type
          end
        )
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError
        ::Vault::Responses::April.new(
          OpenStruct.new(status: 443, body: {}.to_json)
        )
      end

      def get_token(user:)
        # token is good for 2 hours
        Rails
          .cache
          .fetch("april-jwt-#{user.id}", expires_in: 20.minutes) do
            token_response(user: user)&.data&.userAccessToken
          end
      end

      def token_response(user:)
        ::Vault::Responses::April.new(
          write_connection.post do |req|
            req.url format_url('/v2/authentication/user/authorize')
            req.headers['Authorization'] =
              "Bearer #{AprilPartnerApi.adapter.get_token}"
            req.headers['Content-Type'] = 'application/json'
            req.body = {
              user_id: user.email,
              application_name: APPLICATION_TYPE,
              tax_year: '2023',
              partner_user_id: user.id.to_s,
              create_user_if_missing: true
            }.to_json
          end
        )
      end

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
