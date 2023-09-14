module Sam
  class Client
    OPEN_TIMEOUT = 4
    READ_TIMEOUT = 12

    def connection
      @connection ||=
        Faraday.new(url: ENV['SAM_URL']) do |conn|
          conn.adapter Faraday.default_adapter
          conn.basic_auth(ENV['SAM_USERNAME'], ENV['SAM_PASSWORD'])
          conn.options[:open_timeout] = OPEN_TIMEOUT
          conn.options[:read_timeout] = READ_TIMEOUT
          conn.options[:timeout] = READ_TIMEOUT
          conn.request(
            :retry,
            { methods: %i[post], exceptions: [Faraday::TimeoutError] }
          )
        end
    end

    def ask(data:)
      Vault::Responses::Generic.new(
        connection.post do |req|
          req.url '/'
          req.headers['Content-Type'] = 'application/json'
          req.body = data.to_json
        end
      )
    end
  end
end
