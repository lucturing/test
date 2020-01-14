module Galileo
  class Client
    attr_accessor :access_token, :refresh_token, :auth_response

    def initialize
      fetch_access_token
      self
    end

    def api_url
      case ENV['GALILEO_ENV']
      when 'production'
        'https://production.galileo-ft.com'
      else
        'https://sandbox.galileo-ft.com'
      end
    end

    def fetch_access_token
      @auth_response = post(
        resource: '/login',
        data: {
          username: ENV['GALILEO_USERNAME'],
          password: ENV['GALILEO_PASSWORD']
        }
      )

      if auth_response.success?
        @access_token = auth_response.data.access_token
        @refresh_token = auth_response.data.refresh_token
      else
        raise Errors::LoginException.new("Access Token could not be retrieved: #{auth_response.msg}")
      end
    end

    def post(resource:, data: {})
      Response.new(
        connection.post do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = 'application/json'

          if access_token.present?
            req.headers["Authorization"] = "Bearer #{access_token}"
          end

          req.body = data.to_json
        end
      )
    end

    def format_url(path)
      "/intserv/4.0#{path[0] == '/' ? path : "/#{path}"}"
    end

    def connection
      @connection ||= Faraday.new(url: api_url) do |faraday|
        faraday.response :logger do |logger|
          # logger.filter()
        end
        faraday.adapter Faraday.default_adapter
      end
    end
  end
end