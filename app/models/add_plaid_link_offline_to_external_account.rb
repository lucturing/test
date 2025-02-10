# == Schema Information
#
# Table name: add_plaid_link_offline_to_external_accounts
#
#  id                 :bigint           not null, primary key
#  plaid_link_offline :boolean
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
class AddPlaidLinkOfflineToExternalAccount < ApplicationRecord
  add_column :external_accounts, :plaid_link_offline, :boolean, default: false
end
