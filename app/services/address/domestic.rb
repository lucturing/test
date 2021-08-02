module Address
  class Domestic
    attr_reader :street_line_1, :street_line_2, :city, :state, :zip_code

    def initialize(street_line_1:, street_line_2: nil, city:, state:, zip_code:)
      @street_line_1 = street_line_1
      @street_line_2 = street_line_2
      @city = city
      @state = state
      @zip_code = zip_code
    end

    def ==(other)
      return false unless other.present? && other.respond_to?(:to_hash)
      other.to_hash == to_hash
    end

    def to_hash
      {
        street_line_1: street_line_1,
        street_line_2: street_line_2,
        city: city,
        state: state,
        zip_code: zip_code
      }
    end

    def inspect
      "#<#{self.class.name} #{to_hash.map { |k, v| "#{k}: #{v.nil? ? 'nil' : v}" }.join(', ')}>"
    end

    alias_method :postal_code, :zip_code
    alias_method :to_s, :inspect
  end
end
