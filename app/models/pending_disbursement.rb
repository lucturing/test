# == Schema Information
#
# Table name: pending_disbursements
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  error_message   :string
#  process_on      :date             not null
#  processed_at    :datetime
#  source_type     :string           not null
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  source_id       :integer          not null
#  target_id       :integer          not null
#  tran_id         :integer          not null
#  transfer_id     :integer
#
# Indexes
#
#  index_pending_disbursements_on_process_on                 (process_on)
#  index_pending_disbursements_on_processed_at               (processed_at)
#  index_pending_disbursements_on_source_id_and_source_type  (source_id,source_type)
#  index_pending_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_pending_disbursements_on_tran_id                    (tran_id)
#  index_pending_disbursements_on_transfer_id                (transfer_id)
#  pending_disb_tran_target_uniq                             (tran_id,target_type,target_id) UNIQUE
#
class PendingDisbursement < ApplicationRecord
  belongs_to :tran
  belongs_to :source, polymorphic: true
  belongs_to :transfer, optional: true
  belongs_to :target, polymorphic: true

  validates :amount_in_cents,
            :process_on,
            :target_type,
            :target_id,
            :tran_id,
            :source_id,
            :source_type,
            presence: true

  scope :unprocessed, -> { where(processed_at: nil) }

  class << self
    def enqueue_eligible_disbursements
      for_today_processing
        .group_by(&:target_id)
        .map do |target_id, _pds|
          PendingDisbursements::ApplyJob.perform_later(target_id:)
        end
    end

    def for_today_processing
      where(process_on: Date.current).unprocessed
    end
  end

  def affects_subaccount?
    target_type.in? %w[Goal BillReserve]
  end

  def parent_successful?
    return true if transfer&.status == 'sent'

    case source_type
    when CheckDeposit.name
      !source.status.in?(CheckDeposit::FAILED_STATUSES)
    when Transfer.name
      source.status == 'sent'
    end
  end

  def process
    return false if processed_at

    if affects_subaccount? && !target.archived? && parent_successful?
      apply_to_subaccount
    end

    update(processed_at: Time.now.utc)
  end

  # @todo Investigate getting rid of this.
  def apply_to_subaccount
    # sometimes users beat us to it with "Spend From" in UI
    already_adjusted = target.ledger_items.where(source: tran).present?
    if already_adjusted
      update(error_message: 'Trans previously applied to goal')
      return false
    end

    if amount_in_cents < 0
      if amount_in_cents.abs > target.balance_in_cents
        update(
          error_message:
            'Debit failure - Amount of disbursement exceeds goal balance'
        )
        return false
      end
      target.ledger_items.create(
        source: tran,
        credit_amount_in_cents: 0,
        debit_amount_in_cents: amount_in_cents.abs,
        ending_balance_in_cents: target.balance_in_cents - amount_in_cents.abs,
        originated_from: 'PendingDisbursement#apply_to_subaccount'
      )
    else
      target.ledger_items.create(
        source: tran,
        credit_amount_in_cents: amount_in_cents.abs,
        debit_amount_in_cents: 0,
        ending_balance_in_cents:
          target.reload.balance_in_cents + amount_in_cents.abs,
        originated_from: 'PendingDisbursement#apply_to_subaccount'
      )
    end
    tran.update(subaccount_id: target.id,
                envelope_amount_in_cents: amount_in_cents)
  end
end
