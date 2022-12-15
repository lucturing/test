# == Schema Information
#
# Table name: user_features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_user_features_on_name  (name) UNIQUE
#
FactoryBot.define do
  factory :user_feature do
    name { 'personal_account' }
    description { 'Accounts, personalwise' }
  end
end
