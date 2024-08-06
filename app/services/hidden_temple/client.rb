module HiddenTemple
  class Client
    def self.online?
      ENV['HT_ENABLED'] == 'true'
    end

    def api_url
      ENV['HT_API_URL']
    end

    def post(resource:, data: {})
      connection.post do |req|
        req.url format_url(resource)
        req.headers['Content-Type'] = 'application/json'
        req.headers['Accept'] = 'application/json'
        req.body = data.to_json
      end
    rescue Faraday::ConnectionFailed, Faraday::SSLError => e
      OpenStruct.new(status: 443, body: { error: e }.to_json)
    end

    def get(resource:, data: {})
      connection.get do |req|
        req.url format_url(resource)
        req.headers['Content-Type'] = 'application/json'
        req.headers['Accept'] = 'application/json'
        req.body = data.to_json
      end
    rescue Faraday::ConnectionFailed, Faraday::SSLError => e
      OpenStruct.new(status: 443, body: { error: e }.to_json)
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
