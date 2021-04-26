module Treasury
  class Client
    def api_url
      ENV['TP_API_URL']
    end

    def post(
      resource:,
      data: {},
      idempotency_key: nil,
      content_type: 'application/json'
    )
      Response.new(
        write_connection.post do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = content_type
          req.headers['X-Idempotency-Key'] = idempotency_key if idempotency_key
          req.body = data.to_json
        end
      )
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError
      Response.new(OpenStruct.new(status: 443, body: {}.to_json))
    end

    def patch(
      resource:,
      data: {},
      idempotency_key: nil,
      content_type: 'application/json'
    )
      Response.new(
        write_connection.patch do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = content_type
          req.headers['X-Idempotency-Key'] = idempotency_key if idempotency_key
          req.body = data.to_json
        end
      )
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError
      Response.new(OpenStruct.new(status: 443, body: {}.to_json))
    end

    def get(
      resource:,
      data: {},
      idempotency_key: nil,
      content_type: 'application/json'
    )
      Response.new(
        read_connection.get do |req|
          req.url format_url(resource)
          req.headers['Content-Type'] = content_type
          req.headers['X-Idempotency-Key'] = idempotency_key if idempotency_key
          req.body = data.to_json
        end
      )
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError
      Response.new(OpenStruct.new(status: 443, body: {}.to_json))
    end

    def format_url(path)
      "#{path[0] == '/' ? path : "/#{path}"}"
    end

    def read_connection
      @connection ||=
        Faraday.new(url: api_url) do |connection|
          connection.adapter Faraday.default_adapter
          connection.basic_auth(
            ENV.fetch('TP_API_KEY'),
            ENV.fetch('TP_API_SECRET')
          )
          connection.options[:open_timeout] = 4
          connection.options[:read_timeout] = 12
          connection.options[:timeout] = 12
        end
    end

    def write_connection
      @connection ||=
        Faraday.new(url: api_url) do |connection|
          connection.adapter Faraday.default_adapter
          connection.basic_auth(
            ENV.fetch('TP_API_KEY'),
            ENV.fetch('TP_API_SECRET')
          )
          connection.options[:open_timeout] = 4
          connection.options[:read_timeout] = 15
          connection.options[:timeout] = 25
        end
    end
  end
end
