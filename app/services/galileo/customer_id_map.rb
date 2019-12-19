module Galileo
  class CustomerIdMap
    TYPES = {
      drivers_license: 1,
      ssn: 2,
      green_card: 3,
      passport: 4,
      visa: 5,
      matricula_consular: 6,
      rfdc: 7,
      cde: 8,
      social_insurance: 9,
      citizenship_papers: 10,
      canadian_drivers_license: 11,
      ccard_details: 12,
      state_id: 13,
      client_generated: 14,
      itin: 15
    }

    def self.lookup(id_type)
      TYPES[id_type.to_sym]
    end
  end
end