module Treasury
  class Client
    def api_url
      case ENV['TP_ENV']
      when 'production'
        'https://api.treasuryprime.com'
      else
        'https://api.sandbox.treasuryprime.com'
      end
    end

    def post(resource:, data: {})
      Response.new(
        connection.post do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = 'application/json'
          req.body = data.to_json
        end
      )
    end

    def get(resource:, data: {})
      Response.new(
        connection.get do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = 'application/json'
          req.body = data.to_json
        end
      )
    end

    def format_url(path)
      "#{path[0] == '/' ? path : "/#{path}"}"
    end

    def connection
      @connection ||=
        Faraday.new(url: api_url) do |builder|
          builder.basic_auth(
            ENV.fetch('TP_API_KEY'),
            ENV.fetch('TP_API_SECRET')
          )
          builder.response :logger
        end
    end
  end
end
