# == Schema Information
#
# Table name: balance_snapshots
#
#  id                          :bigint           not null, primary key
#  available_balance           :integer
#  available_to_spend          :integer
#  bill_reserve_balance        :integer
#  bill_reserve_target_balance :integer
#  current_balance             :integer
#  eod_source_balance_in_cents :integer
#  obj_type                    :string
#  recorded_at                 :datetime
#  savings_balance             :integer
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  obj_id                      :integer
#
# Indexes
#
#  index_balance_snapshots_on_obj_id_and_recorded_at  (obj_id,recorded_at)
#  index_balance_snapshots_on_obj_type_and_obj_id     (obj_type,obj_id)
#

FactoryBot.define do
  factory :balance_snapshot do
    recorded_at { "2020-01-08 15:43:28" }
    account_id { 1 }
    balance { 1 }
    balance_without_pending { 1 }
  end
end
