FactoryBot.define do
  sequence :email do |n|
    "fake_user_#{n}@test.com"
  end

  # start at 1000000 and increment up
  sequence :phone_number do |n|
    num = 1 * (10**6) + n
    num.to_s
  end

  factory :pfm_user do
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    email
    phone_number
    password { "Test1234@" }
  end
end