# == Schema Information
#
# Table name: device_tokens
#
#  id         :bigint           not null, primary key
#  active     :boolean
#  env        :string
#  token      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#

FactoryBot.define do
  factory :device_token do
    user_id { 1 }
    token { "MyString" }
    active { false }
    env { "MyString" }
  end
end
