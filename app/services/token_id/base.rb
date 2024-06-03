module TokenId
  class Base
    IDEMPOTENCY_ERROR = 'TokenAlreadyExists'
    DATA_ERROR = 'InvalidData'
    SYSTEM_IDEMPOTENCY_KEY = 'system-idempotency-key'

    class TokenIdError < StandardError
    end
    class ApiFailure < TokenIdError
    end
    class ValidationFailure < TokenIdError
    end

    private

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
