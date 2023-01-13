module TokenId
  class Ssn
    IDEMPOTENCY_ERROR = 'TokenAlreadyExists'
    DATA_ERROR = 'InvalidData'
    SYSTEM_IDEMPOTENCY_KEY = 'system-idempotency-key'

    class TokenIdError < StandardError
    end
    class ApiFailure < TokenIdError
    end
    class IdempotencyFailure < TokenIdError
    end
    class ValidationFailure < TokenIdError
    end

    def self.delete_idempotency(token:, idempotency_key:)
      new(ssn: nil).delete_idempotency(token: token, key: idempotency_key)
    end

    def self.tokenize(ssn, idempotency_key: nil)
      new(ssn: ssn, idempotency_key: idempotency_key).tokenize
    end

    def initialize(ssn:, idempotency_key: nil)
      @ssn = ssn
      @idempotency_key = idempotency_key
    end

    # POST /tokens
    # This is a utility method; SSNs should not be sent to the platform directly
    # so if you find yourself using it in production code, ask yourself (and others)
    # if this is a bad idea
    def tokenize(key: nil)
      request_headers = headers(key) || headers(idempotency_key)
      response =
        api.post('/tokens', { type: 'ssn', data: ssn }.to_json, request_headers)
      body = OpenStruct.new(JSON.parse(response.body))
      return body if response.success? || body.error_code == IDEMPOTENCY_ERROR

      if body.error_code == DATA_ERROR
        raise ApiFailure, 'Invalid data'
      else
        raise ValidationFailure, { status: response.status, body: body }
      end
    rescue JSON::ParserError,
           Faraday::ConnectionFailed,
           Faraday::TimeoutError => e
      raise ApiFailure, e
    end

    # DELETE /tokens/{tokenId}/idempotency-key/{idempotency-key}
    def delete_idempotency(token:, key:)
      response = api.delete("/tokens/#{token}/idempotency-key/#{key}")
      return response if response.success?

      raise ApiFailure, { status: response.status, body: response.body }.to_json
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      raise ApiFailure, e
    end

    def revoke_idempotency
      response = tokenize(key: SYSTEM_IDEMPOTENCY_KEY)
      existing_key = response.existing_idempotency_key
      new_token = response.id

      response =
        if existing_key
          token = tokenize(key: existing_key).id
          if token.blank?
            raise IdempotencyFailure, response.existing_idempotency_key
          end

          delete_idempotency(token: token, key: existing_key)
        else
          delete_idempotency(token: new_token, key: SYSTEM_IDEMPOTENCY_KEY)
        end
      response.success?
    end

    private

    attr_reader :ssn, :idempotency_key

    def headers(key)
      key.present? ? { 'Idempotency-Key' => key } : nil
    end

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
