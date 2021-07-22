module TokenId
  # This is a utility class; SSNs should not be sent to the platform directly
  # so if you find yourself using it in production code, ask yourself (and others)
  # if this is a bad idea
  class Ssn
    class TokenizationFailure < StandardError
    end

    def self.tokenize(ssn)
      new(ssn: ssn).tokenize
    end

    def initialize(ssn:)
      @ssn = ssn
    end

    def tokenize
      response = api.post('/tokens', { type: 'ssn', data: ssn }.to_json)
      return JSON.parse(response.body)['id'] if response.success?
      raise TokenizationFailure, response.body
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      raise TokenizationFailure, e
    end

    private

    attr_reader :ssn

    def api
      @api ||=
        Faraday.new(
          url: ENV.fetch('TOKEN_ID_URL'),
          headers: {
            'x-api-key' => ENV.fetch('TOKEN_ID_KEY'),
            'content-type' => 'application/json'
          }
        ) do |connection|
          connection.request(
            :retry,
            { methods: %i[post], exceptions: [Faraday::TimeoutError] }
          )
        end
    end
  end
end
