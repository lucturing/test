module Expo
  class Receipt
    ENDPOINT = 'https://exp.host/--/api/v2/push/getReceipts'.freeze
    attr_accessor :id

    def initialize(id:)
      @id = id
    end

    def fetch
      JSON.parse(response_body || '{}')
    rescue JSON::ParserError
      {}
    end

    private

    def response_body
      response =
        connection.post do |req|
          req.headers['content-Type'] = 'application/json'
          req.body = payload
        end
      response&.body
    rescue Faraday::ConnectionFailed => e # execution expired or a timeout
      nil
    end

    def payload
      { ids: [id] }.to_json
    end

    def connection
      @connection ||= Faraday.new(url: ENDPOINT)
    end
  end
end
