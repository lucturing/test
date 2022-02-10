# == Schema Information
#
# Table name: affiliates
#
#  id           :bigint           not null, primary key
#  default_slug :string
#  name         :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
FactoryBot.define do
  factory :affiliate do
    name { Faker::Company.name }
  end
end
