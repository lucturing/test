# == Schema Information
#
# Table name: balance_snapshots
#
#  id                      :bigint           not null, primary key
#  balance                 :integer          not null
#  balance_without_pending :integer          not null
#  recorded_at             :datetime         not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#
# Indexes
#
#  index_balance_snapshots_on_account_id_and_recorded_at  (account_id,recorded_at)
#

require 'rails_helper'

RSpec.describe BalanceSnapshot, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
