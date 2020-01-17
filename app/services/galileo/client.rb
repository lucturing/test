module Galileo
  class Client
    def api_url
      case ENV['GALILEO_ENV']
      when 'production'
        'https://production.galileo-ft.com'
      else
        'https://sandbox.galileo-ft.com'
      end
    end

    def access_token
      return @access_token if @access_token.present?
      @access_token = Rails.cache.fetch('galileo-access-token') do
        fetch_access_token
      end
    end

    def refresh_token
      return @refresh_token if @refresh_token
      fetch_access_token
      @refresh_token
    end

    def fetch_access_token
      response = post(
        resource: '/login',
        data: {
          username: ENV['GALILEO_USERNAME'],
          password: ENV['GALILEO_PASSWORD']
        }
      )
      if response.success?
        @refresh_token = response.data.refresh_token
        @access_token = response.data.access_token
      else
        raise Errors::LoginException.new("Access Token could not be retrieved: #{response.msg}")
      end
    end

    def post(resource:, data: {})
      Response.new(
        connection.post do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = 'application/json'

          if @access_token.present?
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