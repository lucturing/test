module Users
  class NameValidator
    MAX_NAME_LENGTH = 35
    INVALID_NAME_REGEX = /[^^A-Za-z\s\&,-]/

    attr_reader :name, :errors

    def initialize(name)
      @name = name
      @errors = []
    end

    def valid?
      return @valid unless @valid.nil?

      errors << 'must be present' if name.blank?

      if name.present? && name.match?(INVALID_NAME_REGEX)
        errors << 'contains unpermitted characters'
      end

      if name.present? && name.length > MAX_NAME_LENGTH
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
