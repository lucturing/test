FactoryBot.define do
  factory :address, class: Address::Domestic do
    street_line_1 { Faker::Address.street_address }
    street_line_2 { nil }
    city { Faker::Address.city }
    state { Faker::Address.state_abbr }
    postal_code { Faker::Address.zip }

    initialize_with { new(**attributes) }
  end
end
