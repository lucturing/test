class Address
  attr_reader :street_line_1, :street_line_2, :city, :state, :zip_code
  alias_method :postal_code, :zip_code

  def initialize(street_line_1:, street_line_2: nil, city:, state:, zip_code:)
    @street_line_1 = street_line_1
    @street_line_2 = street_line_2
    @city = city
    @state = state
    @zip_code = zip_code
  end
end
