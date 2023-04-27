class AuthToken
  def self.verify(token)
    AuthToken::Verifier.new(token).verify!
  end

  class Verifier
    attr_accessor :token, :payload, :header, :expired, :valid

    def initialize(token)
      @token = token
    end

    def verify!
      payload, header = decode
      self.payload = payload.with_indifferent_access
      self.header = header.with_indifferent_access
      self.valid = true
      self
    rescue JWT::DecodeError, JWT::ExpiredSignature
      self.expired = true
      self
    end

    def valid?
      valid
    end

    def expired?
      expired
    end

    private

    def decode
      validate = true
      JWT.decode(
        token,
        Rails.application.secrets.secret_key_base,
        validate,
        algorithm: 'HS256'
      )
    end
  end
end
