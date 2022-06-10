# == Schema Information
#
# Table name: plaid_identity_owners
#
#  id                :bigint           not null, primary key
#  confidence_scores :jsonb            not null
#  emails            :string
#  names             :string
#  phone_numbers     :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  counterparty_id   :integer          not null
#
# Indexes
#
#  index_plaid_identity_owners_on_counterparty_id  (counterparty_id)
#
class PlaidIdentityOwner < ApplicationRecord
  belongs_to :counterparty
end
