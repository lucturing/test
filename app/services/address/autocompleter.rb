module Address
  class Autocompleter
    attr_reader :zipcode, :address_prefix, :client

    def initialize(zipcode:, address_prefix:)
      @zipcode = zipcode
      @address_prefix = ENV['SERVER_ENV'] == 'production' ? address_prefix : "2 s"
      @client = Lob::Client.new(api_key: ENV.fetch("LOB_KEY"))
    end

    def city
      @city ||= if suggestions.one?
        suggestions.first['city']
      elsif suggestions.present?
        frequency_by_count(suggestions.map{|s| s['city']})[0][0]
      else
        nil
      end
    end

    def state
      @state ||= if suggestions.one?
        suggestions.first['state']
      elsif suggestions.present?
        frequency_by_count(suggestions.map{|s| s['state']})[0][0]
      else
        nil
      end
    end

    private

    def frequency_by_count(arr)
      return [[nil,nil]] if arr.empty?
      arr.each_with_object(Hash.new(0)) do |key, hash|
        hash[key] += 1
      end.sort_by do |k, v|
        -v
      end
    end

    def suggestions
      lob_results['suggestions']
    end

    def lob_results
      @lob_results ||= client.us_autocompletions.autocomplete(
        address_prefix: address_prefix,
        zip_code: zipcode
      )
    rescue ArgumentError => e
      { 'suggestions' => [] }
    end
  end
end