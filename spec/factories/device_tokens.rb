# == Schema Information
#
# Table name: device_tokens
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  token      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_device_tokens_on_active   (active)
#  index_device_tokens_on_token    (token)
#  index_device_tokens_on_user_id  (user_id)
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
