module Address
  class NameValidator
    MAX_STREET_LENGTH = 35
    MAX_CITY_LENGTH = 18
    VALID_ADDRESS_LINE_REGEX = /\A[A-Za-z\d\s\&,\-\.#]+\z/
    VALID_STATE_REGEX = /\A[A-Z]{2}\z/
    VALID_ZIP_REGEX = /\A\d{5}-?\d{4}?\z/
    TYPES = %i[state city zipcode general].freeze

    attr_reader :name, :type, :errors

    def initialize(name, type: :general)
      @name = name
      @type = type
      @errors = []
    end

    def valid?
      return @valid unless @valid.nil?

      if name.blank?
        errors << 'cannot be blank'
        @valid = false
        return false
      end

      if !name.match?(invalidity_regex)
        msg =
          if type.in?(%i[zipcode state])
            'has an invalid format'
          else
            'contains unpermitted characters'
          end
        errors << msg
      end

      if type == :city && name.length > MAX_CITY_LENGTH
        errors <<
          "must be #{MAX_CITY_LENGTH} characters or less. Please use the shortened version"
      elsif name.length > MAX_STREET_LENGTH
        errors << "cannot be longer than #{MAX_STREET_LENGTH} characters"
      end

      @valid = errors.blank?
    end

    def invalid?
      !valid?
    end

    def error_message
      valid? ? nil : errors.uniq.to_sentence
    end

    private

    def invalidity_regex
      case type
      when :state
        VALID_STATE_REGEX
      when :zipcode
        VALID_ZIP_REGEX
      else
        VALID_ADDRESS_LINE_REGEX
      end
    end
  end
end
