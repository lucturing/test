module Galileo
  class CountryCodeMap

    class << self
      def lookup(country)
        if country.to_s.downcase == 'usa'
          840
        elsif country.to_s.downcase == 'canada'
          124
        else
          nil
        end
      end
    end
  end
end