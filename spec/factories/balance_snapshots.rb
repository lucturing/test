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

FactoryBot.define do
  factory :balance_snapshot do
    recorded_at { "2020-01-08 15:43:28" }
    account_id { 1 }
    balance { 1 }
    balance_without_pending { 1 }
  end
end
