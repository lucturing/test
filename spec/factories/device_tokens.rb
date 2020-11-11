# == Schema Information
#
# Table name: device_tokens
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE)
#  env        :string
#  name       :string
#  platform   :string
#  token      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#

FactoryBot.define do
  factory :device_token do
    user { create(:user) }
    sequence :token do |n|
      "token-#{n}"
    end

    active { true }
  end
end
