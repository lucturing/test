require 'rails_helper'

RSpec.describe Accounts::Tiers::DirectDepositQualifierJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }

  let!(:tx) do
    create(
      :posted_tran,
      account: account,
      direct_deposit: true,
      amount_in_cents: 1_000_000,
      occurred_at: 1.days.ago
    )
  end

  let(:qualifier) { Accounts::Tiers::DirectDepositQualifier.new(tx: tx) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'calls the direct deposit qualifier SO' do
    expect(Accounts::Tiers::DirectDepositQualifier).to receive(:new).with(
      tx: tx
    ).and_return qualifier
    described_class.new.perform(tx_id: tx.id)
  end

  it 'wont call the SO if the tx cannot be found' do
    expect(Accounts::Tiers::DirectDepositQualifier).to_not receive(:new)
    described_class.new.perform(tx_id: 1234)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
