# == Schema Information
#
# Table name: balance_snapshots
#
#  id                :bigint           not null, primary key
#  available_balance :integer
#  current_balance   :integer
#  recorded_at       :datetime
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  account_id        :integer
#
# Indexes
#
#  index_balance_snapshots_on_account_id_and_recorded_at  (account_id,recorded_at)
#

require 'rails_helper'

RSpec.describe BalanceSnapshot, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
