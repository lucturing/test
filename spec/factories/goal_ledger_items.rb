# == Schema Information
#
# Table name: goal_ledger_items
#
#  id                      :bigint           not null, primary key
#  credit_amount_in_cents  :integer          default(0), not null
#  debit_amount_in_cents   :integer          default(0), not null
#  ending_balance_in_cents :integer          not null
#  source_type             :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  goal_id                 :integer          not null
#  source_id               :integer          not null
#
# Indexes
#
#  index_goal_ledger_items_on_goal_id                    (goal_id)
#  index_goal_ledger_items_on_source_id_and_source_type  (source_id,source_type)
#

FactoryBot.define do
  factory :goal_ledger_item do
    goal { create(:goal, account: create(:account)) }
    source { create(:tran) }
    debit_amount_in_cents { 1 }
    credit_amount_in_cents { 1 }
    ending_balance_in_cents { 1 }
  end
end
