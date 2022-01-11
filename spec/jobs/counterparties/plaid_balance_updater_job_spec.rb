require 'rails_helper'

RSpec.describe Counterparties::PlaidBalanceUpdaterJob, type: :job do
  include ActiveJob::TestHelper

  let!(:counterparty) do
    create(:counterparty, :plaid, creator: create(:user), linked: true)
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

    it 'enqueues a Fraud::CounterpartySyncJob' do
      expect(counterparty).to receive(:update_balances)
      expect(Counterparty).to receive(:find_by).with(
        id: counterparty.id
      ).and_return counterparty
      Timecop.freeze do
        expect { perform }.to have_enqueued_job(Fraud::CounterpartySyncJob)
          .at(5.minutes.from_now)
          .with(id: counterparty.id)
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
