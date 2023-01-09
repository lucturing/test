FactoryBot.define do
  factory :address, class: Address::Domestic do
    street_line_1 { Faker::Address.street_address.first(35) }
    street_line_2 { nil }
    city { Faker::Address.city.first(18) }
    state { Faker::Address.state_abbr }
    postal_code { Faker::Address.zip }

    initialize_with { new(**attributes) }
  end
end
