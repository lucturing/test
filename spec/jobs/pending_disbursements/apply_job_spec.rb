require 'rails_helper'

RSpec.describe PendingDisbursements::ApplyJob, type: :job do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:transfer) do
    create(
      :transfer,
      creator: user,
      to: goal,
      from: create(:counterparty, creator: user),
      amount_in_cents: 1000,
      process_on: 1.day.ago
    )
  end
  let(:tx) { create(:tran, account: account, transfer_id: transfer.id) }
  let(:pd) do
    create(
      :pending_disbursement,
      target: goal,
      source: transfer,
      amount_in_cents: transfer.amount_in_cents,
      process_on: Date.current,
      tran: tx
    )
  end
  include ActiveJob::TestHelper

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'without an id' do
    it 'enqueues all eligible disbursements' do
      expect(PendingDisbursement).to receive(
        :enqueue_eligible_disbursements
      ).and_return true
      described_class.new.perform
    end
  end

  context 'with an id' do
    it 'processes the pending disbursements for the account' do
      expect(pd.processed_at).to eq nil
      described_class.new.perform(target_id: goal.id)
      expect(pd.reload.processed_at).to_not eq nil
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
