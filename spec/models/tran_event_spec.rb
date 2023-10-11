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
require 'rails_helper'

RSpec.describe TranEvent, type: :model do
  describe '.fraud_sync_eligible' do
    let!(:hold_synced) do
      create :tran_event, :hold, sardine_synced_at: Time.current
    end
    let!(:release_synced) do
      create :tran_event, :release, sardine_synced_at: Time.current
    end
    let!(:hold) { create :tran_event, :hold }
    let!(:withdrawal) { create :tran_event, :withdrawal }
    let!(:release) { create :tran_event, :release }

    it 'only returns hold or release events without a sardine sync timestamp' do
      expect(described_class.fraud_sync_eligible).to contain_exactly(
        hold,
        release
      )
    end
  end
end
