module Users
  class EmailValidator
    MAX_LENGTH = 50
    VALID_EMAIL_REGEX = URI::MailTo::EMAIL_REGEXP

    attr_reader :email, :errors

    def initialize(email)
      @email = email
      @errors = []
    end

    def valid?
      return @valid unless @valid.nil?

      if email.blank?
        errors << 'cannot be blank'
        @valid = false
        return false
      end

      if !email.match?(VALID_EMAIL_REGEX)
        errors << 'must be a valid email address'
      end

      if email.length > MAX_LENGTH
        errors << "cannot be longer than #{MAX_LENGTH} characters"
      end

      @valid = errors.blank?
    end

    def invalid?
      !valid?
    end

    def error_message
      valid? ? nil : errors.uniq.to_sentence
    end
  end
end
