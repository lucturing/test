# == Schema Information
#
# Table name: pending_disbursements
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  process_on      :date             not null
#  processed_at    :datetime
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  target_id       :integer          not null
#  tran_id         :integer          not null
#  transfer_id     :integer          not null
#
# Indexes
#
#  index_pending_disbursements_on_process_on                 (process_on)
#  index_pending_disbursements_on_processed_at               (processed_at)
#  index_pending_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_pending_disbursements_on_tran_id                    (tran_id)
#  index_pending_disbursements_on_transfer_id                (transfer_id)
#  pending_disb_tran_target_uniq                             (tran_id,target_type,target_id) UNIQUE
#
class PendingDisbursement < ApplicationRecord
  belongs_to :tran
  belongs_to :transfer
  belongs_to :target, polymorphic: true

  validates :amount_in_cents,
            :process_on,
            :target_type,
            :target_id,
            :tran_id,
            :transfer_id,
            presence: true

  scope :unprocessed, -> { where(processed_at: nil) }

  class << self
    def enqueue_eligible_disbursements
      unprocessed.where(process_on: Date.today).pluck(:id).map do |id|
        PendingDisbursements::ApplyJob.perform_later(id: id)
      end
    end
  end

  def process
    return false if processed_at
    if target_type == 'Goal'
      if amount_in_cents < 0
        # debit from the goal
        target.goal_ledger_items.create(
          source: tran,
          credit_amount_in_cents: 0,
          debit_amount_in_cents: amount_in_cents.abs,
          ending_balance_in_cents: target.balance_in_cents - amount_in_cents.abs
        )
      else
        # credit to the goal
        target.goal_ledger_items.create(
          source: tran,
          credit_amount_in_cents: amount_in_cents,
          debit_amount_in_cents: 0,
          ending_balance_in_cents: target.balance_in_cents + amount_in_cents
        )
      end
    end
    update(processed_at: Time.now.utc)
  end
end
