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

class LedgerItem < ApplicationRecord
  attr_accessor :skip_funding_trigger

  belongs_to :subaccount
  belongs_to :goal, foreign_key: :subaccount_id, optional: true
  belongs_to :source, polymorphic: true

  validates_presence_of :credit_amount_in_cents,
                        :debit_amount_in_cents,
                        :ending_balance_in_cents,
                        :source_type,
                        :source_id,
                        :subaccount_id

  validates :ending_balance_in_cents,
            numericality: {
              greater_than_or_equal_to: 0
            }

  after_create :trigger_funding_level_check
  after_save :trigger_parent_balance_update,
             if: :saved_change_to_ending_balance_in_cents?
  after_destroy :trigger_parent_balance_update
  after_commit :instrument_save

  def trigger_funding_level_check
    return if skip_funding_trigger
    return unless subaccount.is_a?(Goal)

    subaccount.trigger_funding_level_check
  end

  def trigger_parent_balance_update
    subaccount.update_balance

    trigger_funding_level_check if subaccount.is_a?(Goal)
  end

  def instrument_save
    if subaccount.is_a?(Goal)
      Sockets::Deliverer.new(
        obj: subaccount,
        event: Sockets::Deliverer::EVENTS[:goal_update]
      ).process
    elsif subaccount.is_a?(BillReserve)
      Sockets::Deliverer.new(
        obj: subaccount.bill,
        event: Sockets::Deliverer::EVENTS[:bill_update]
      ).process
    end
  end
end
