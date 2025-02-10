# == Schema Information
#
# Table name: add_plaid_link_offline_to_external_accounts
#
#  id                 :bigint           not null, primary key
#  plaid_link_offline :boolean
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#
require 'rails_helper'

RSpec.describe AddPlaidLinkOfflineToExternalAccount, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
