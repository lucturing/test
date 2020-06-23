module HiddenTemple
  class Client
    def api_url
      ENV['HT_API_URL']
    end

    def post(resource:, data: {})
      connection.post do |req|
        req.url format_url(resource)
        req.headers['Content-Type'] = 'application/json'
        req.body = data.to_json
      end
    end

    def get(resource:, data: {})
      connection.get do |req|
        req.url format_url(resource)
        req.headers['Content-Type'] = 'application/json'
        req.body = data.to_json
      end
    end

    def format_url(path)
      "#{path[0] == '/' ? path : "/#{path}"}"
    end

    def connection
      @connection ||=
        Faraday.new(url: api_url) do |connection|
          connection.adapter Faraday.default_adapter
        end
    end
  end
end
