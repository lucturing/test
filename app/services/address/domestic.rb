module Address
  class Domestic
    attr_reader :street_line_1, :street_line_2, :city, :state, :postal_code

    def initialize(
      street_line_1: nil,
      street_line_2: nil,
      city: nil,
      state: nil,
      postal_code: nil
    )
      @street_line_1 = street_line_1&.to_s
      @street_line_2 = street_line_2&.to_s
      @city = city&.to_s
      @state = state&.to_s
      @postal_code = postal_code&.to_s
    end

    def ==(other)
      return false unless other.present? && other.respond_to?(:to_hash)

      other.to_hash == to_hash
    end

    def to_hash
      {
        street_line_1: street_line_1&.strip&.presence,
        street_line_2: street_line_2&.strip&.presence,
        city: city&.strip&.presence,
        state: state&.strip&.presence,
        postal_code: postal_code&.strip&.presence
      }
    end

    def to_address_line
      "#{street_line_1}#{street_line_2 ? " #{street_line_2}" : ''} #{city}, #{state} #{postal_code}"
    end

    def blank?
      to_hash.compact.blank?
    end

    def usable?
      [street_line_1, city, state, postal_code].all?(&:present?)
    end

    def valid?
      Address::Verifier.new(
        street_address_one: street_line_1,
        city:,
        state:,
        zipcode: postal_code
      ).verified?
    end

    def inspect
      "#<#{self.class.name} #{to_hash.map do |k, v|
                                "#{k}: #{v.nil? ? 'nil' : v}"
                              end.join(', ')}>"
    end

    alias to_s inspect
  end
end
