# == Schema Information
#
# Table name: profiles
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  date_of_birth            :date
#  individual_annual_income :string
#  occupation               :string
#  pay_frequency            :string
#  source_of_income         :string
#  ssn                      :binary
#  ssn_iv                   :binary
#  ssn_key                  :binary
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  user_id                  :integer          not null
#
# Indexes
#
#  index_profiles_on_user_id  (user_id) UNIQUE
#

FactoryBot.define do
  factory :profile do
    date_of_birth { "2019-12-17" }
    street_address_1 { "MyString" }
    street_address_2 { "MyString" }
    zipcode { "MyString" }
    city { "MyString" }
    state { "MyString" }
  end
end
