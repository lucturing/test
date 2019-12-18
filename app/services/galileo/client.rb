module Galileo
  class Client
    API_URL = 'https://sandbox.galileo-ft.com'

    attr_accessor :access_token, :refresh_token

    def initialize
      fetch_access_token
      self
    end

    def fetch_access_token
      response = post({
        username: ENV['GALILEO_USERNAME'],
        password: ENV['GALILEO_PASSWORD']
      })

      if response.success?
        @access_token = response.data.access_token
        @refresh_token = response.data.refresh_token
      else
        raise Errors::LoginException.new("Access Token could not be retrieved: #{response.msg}")
      end
    end

    def post(data = {})
      Response.new(
        connection.post do |req|
          req.url format_url('/login')
          req.headers['Content-Type'] = 'application/json'
          req.body = data.to_json
        end
      )
    end

    def format_url(path)
      "/intserv/4.0#{path[0] == '/' ? path : "/#{path}"}"
    end

    def connection
      @connection ||= Faraday.new(url: API_URL) do |faraday|
        faraday.response :logger do |logger|
          # logger.filter()
        end
        faraday.adapter Faraday.default_adapter
      end
    end
  end
end