module Users
  class NameValidator
    MAX_NAME_LENGTH = 35
    VALID_NAME_REGEX = /\A[A-Za-z\s'-]+\z/

    attr_reader :name, :errors

    def initialize(name)
      @name = name
      @errors = []
    end

    def valid?
      return @valid unless @valid.nil?

      if name.blank?
        errors << 'cannot be blank'
        @valid = false
        return false
      end

      if !name.match?(VALID_NAME_REGEX)
        errors << 'can only contain letters, apostrophes or dashes'
      end

      if name.length > MAX_NAME_LENGTH
        errors << "cannot be longer than #{MAX_NAME_LENGTH} characters"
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
