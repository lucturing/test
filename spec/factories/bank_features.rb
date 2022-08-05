# == Schema Information
#
# Table name: bank_features
#
#  id                 :bigint           not null, primary key
#  activated_at       :datetime
#  name               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  admin_overrider_id :integer
#
# Indexes
#
#  index_bank_features_on_account_id_and_name  (account_id,name) UNIQUE
#  index_bank_features_on_activated_at         (activated_at)
#
FactoryBot.define do
  factory :bank_feature do
    account { create(:account) }
    name { Bank::FEATURES.first }
    activated_at { Time.current }
  end
end
