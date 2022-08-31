# == Schema Information
#
# Table name: ledger_items
#
#  id                      :bigint           not null, primary key
#  credit_amount_in_cents  :integer          default(0), not null
#  debit_amount_in_cents   :integer          default(0), not null
#  ending_balance_in_cents :integer          not null
#  notes                   :string
#  originated_from         :string
#  source_type             :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  source_id               :integer          not null
#  subaccount_id           :integer          not null
#
# Indexes
#
#  index_ledger_items_on_source_id_and_source_type  (source_id,source_type)
#  index_ledger_items_on_subaccount_id              (subaccount_id)
#

FactoryBot.define do
  factory :ledger_item do
    source { create(:tran) }
    debit_amount_in_cents { 1 }
    credit_amount_in_cents { 1 }
    ending_balance_in_cents { 1 }
  end
end
