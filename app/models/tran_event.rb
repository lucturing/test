# == Schema Information
#
# Table name: tran_events
#
#  id                       :bigint           not null, primary key
#  account_balance_in_cents :integer
#  amount_in_cents          :integer          not null
#  check_number             :string
#  date                     :date             not null
#  desc                     :string
#  extended_timestamp       :datetime
#  external_type            :string           not null
#  fingerprint              :string
#  is_chargeback            :boolean          default(FALSE)
#  processed_at             :datetime
#  related_transfer_ids     :text             default([]), not null, is an Array
#  sardine_synced_at        :datetime
#  summary                  :string
#  type_source              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  ach_id                   :string
#  billpay_payment_id       :string
#  book_id                  :string
#  check_id                 :string
#  external_id              :string           not null
#  trace_id                 :string
#  tran_id                  :integer
#  wire_id                  :string
#
# Indexes
#
#  index_tran_events_on_account_id   (account_id)
#  index_tran_events_on_check_id     (check_id)
#  index_tran_events_on_external_id  (external_id) UNIQUE
#  index_tran_events_on_trace_id     (trace_id)
#  index_tran_events_on_tran_id      (tran_id)
#
class TranEvent < ApplicationRecord
  include Traceable
  traceable_on :trace_id, :amount_in_cents, :tran_id

  HOLD_KEY = 'hold'
  RELEASE_KEY = 'hold_release'
  WITHDRAWAL_KEY = 'withdrawal'
  DEPOSIT_KEY = 'deposit'

  scope :fraud_sync_eligible,
        -> { hold.or(release).where(sardine_synced_at: nil) }
  scope :hold, -> { where(external_type: HOLD_KEY) }
  scope :release, -> { where(external_type: RELEASE_KEY) }
  scope :clearance, -> { where(external_type: [WITHDRAWAL_KEY, DEPOSIT_KEY]) }

  belongs_to :tran, optional: true
  belongs_to :check_deposit,
             optional: true,
             primary_key: :tp_id,
             foreign_key: :check_id
  belongs_to :account

  def hold?
    external_type == HOLD_KEY
  end

  def release?
    external_type == RELEASE_KEY
  end

  def tp_data
    account.vault_client.transaction_api.get(id: external_id)
  end
end
