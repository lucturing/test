module Users
  class PasswordValidator
    attr_reader :password, :errors

    def initialize(password)
      @password = password
      @errors = []
    end

    def valid?
      return @valid unless @valid.nil?

      if password.blank?
        errors << 'cannot be blank'
        @valid = false
        return false
      end

      errors << 'must have at least 1 number' if !password.match?(/[0-9]/)
      errors << 'must be more than 8 characters' if password.length < 8
      if !password.match?(/[A-Z]/)
        errors << 'must have at least 1 capital letter'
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
