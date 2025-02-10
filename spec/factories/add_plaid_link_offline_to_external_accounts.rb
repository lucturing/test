# == Schema Information
#
# Table name: add_plaid_link_offline_to_external_accounts
#
#  id                 :bigint           not null, primary key
#  plaid_link_offline :boolean
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
FactoryBot.define do
  factory :add_plaid_link_offline_to_external_account do
    plaid_link_offline { false }
  end
end
