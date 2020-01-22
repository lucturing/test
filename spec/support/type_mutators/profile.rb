module TypeMutators
  class Profile
    def self.present(obj)
      {
        'city' => obj.city,
        'dateOfBirth' => obj.date_of_birth&.iso8601,
        'individualAnnualIncome' => obj.individual_annual_income,
        'occupation' => obj.occupation,
        'payFrequency' => obj.pay_frequency,
        'sourceOfIncome' => obj.source_of_income,
        'state' => obj.state,
        'streetAddress1' => obj.street_address_1,
        'streetAddress2' => obj.street_address_2,
        'zipcode' => obj.zipcode
      }
    end
  end
end