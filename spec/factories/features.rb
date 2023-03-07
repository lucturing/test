# == Schema Information
#
# Table name: features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  type        :string           default("UserFeature"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_features_on_name  (name) UNIQUE
#
FactoryBot.define do
  factory :user_feature do
    name { 'personal_account' }
    description { 'Accounts, personalwise' }
  end

  factory :team_feature do
    name { 'smart_bills' }
    description { 'Bills that are smart-like' }
  end
end
