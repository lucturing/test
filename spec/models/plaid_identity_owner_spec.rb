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
require 'rails_helper'

RSpec.describe PlaidIdentityOwner, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
