module Address
  class Verifier
    attr_reader :street_address_one, :city, :state, :zipcode, :client

    # SEE https://www.lob.com/docs#us-verification-test-environment FOR MORE INFO
    def initialize(street_address_one:, city:, state:, zipcode:)
      @street_address_one =
        ENV['SERVER_ENV'] == 'production' ? street_address_one : 'deliverable'
      @city = city
      @state = state
      @zipcode = ENV['SERVER_ENV'] == 'production' ? zipcode : '11111'
      @client = Lob::Client.new(api_key: ENV.fetch('LOB_KEY'))
    end

    def verified?
      return false unless deliverability.is_a?(String)

      # https://docs.lob.com/#tag/US-Verifications
      # Matches deliverable, deliverable_missing_unit, deliverable_incorrect_unit
      # We don't pass in the secondary line so these statuses are fine
      deliverability.match? /^deliverable/
    end

    private

    def deliverability
      @deliverability ||= lob_results['deliverability']
    end

    def lob_results
      @lob_results ||=
        client.us_verifications.verify(
          primary_line: street_address_one,
          city: city,
          state: state,
          zip_code: zipcode
        )
    rescue ArgumentError => e
      { 'deliverability' => 'error' }
    end
  end
end
