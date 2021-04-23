require 'rails_helper'

RSpec.describe Counterparties::PlaidBalanceUpdaterJob, type: :job do
  include ActiveJob::TestHelper

  let!(:counterparty) do
    create(
      :counterparty,
      creator: create(:user),
      tp_id: nil,
      plaid_access_token: '1234',
      linked: true
    )
  end

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'without a counterparty id' do
    let(:perform) { described_class.new.perform }

    it 'enqueues a job for eligible counterparties' do
      expect(Counterparties::PlaidBalanceUpdaterJob).to receive(:perform_later)
        .with(id: counterparty.id)
      perform
    end
  end

  context 'with a counterparty id' do
    let(:perform) { described_class.new.perform(id: counterparty.id) }

    it 'calls the updater for the counterparty' do
      expect(counterparty).to receive(:update_balances)
      expect(Counterparty).to receive(:find_by).with(
        id: counterparty.id
      ).and_return counterparty

      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
