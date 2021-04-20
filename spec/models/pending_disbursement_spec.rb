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
require 'rails_helper'

RSpec.describe PendingDisbursement, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }
  let(:transfer) do
    create(
      :transfer,
      from: create(:counterparty, creator: user),
      to: goal,
      amount_in_cents: 10_000,
      creator: user,
      process_on: 3.days.ago,
      completion_estimate: Date.today
    )
  end
  let(:tx) { create(:tran, account: account, amount_in_cents: 10_000) }
  let!(:pd) do
    create(
      :pending_disbursement,
      transfer: transfer,
      target: goal,
      amount_in_cents: 10_000,
      tran: tx,
      process_on: transfer.completion_estimate
    )
  end

  describe '.enqueue_eligible_disbursements' do
    it 'enqueues a job for eligible objects' do
      pd.update(process_on: Date.today)
      expect(PendingDisbursements::ApplyJob).to receive(:perform_later).with(
        id: pd.id
      )
      PendingDisbursement.enqueue_eligible_disbursements
    end
  end
end
