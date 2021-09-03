# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  city             :string
#  full_name        :string
#  name             :string
#  postal_code      :string
#  state_abbr       :string
#  street_address_1 :string
#  street_address_2 :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
FactoryBot.define do
  factory :bank do
    name { "MyString" }
    full_name { "MyString" }
    street_address_1 { "MyString" }
    street_address_2 { "MyString" }
    city { "MyString" }
    state_abbr { "MyString" }
    postal_code { "MyString" }
  end
end
