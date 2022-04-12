require 'rails_helper'

RSpec.describe Fraud::AssessTransferRiskJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create :account }
  let!(:xfer) do
    create :transfer, :ach_debit, account: account, process_on: Date.current
  end
  let!(:sameday_xfer) do
    create :transfer,
           :ach_debit,
           service: :sameday,
           account: account,
           process_on: Date.current
  end
  let(:perform) { described_class.new.perform(transfer_id: xfer.id) }

  context 'no transfer ID' do
    it 'enqueues the job' do
      expect { described_class.perform_later }.to have_enqueued_job(
        described_class
      ).on_queue(:low)
    end

    it 'enqueues jobs to check on standard transfers that will process today' do
      expect { described_class.perform_now(service: :standard) }.to enqueue_job(
          described_class
        )
        .with(transfer_id: xfer.id)
        .exactly(:once)
        .on_queue(:low)
    end

    it 'enqueues jobs to check on sameday transfers that will process today' do
      expect { described_class.perform_now(service: :sameday) }.to enqueue_job(
          described_class
        )
        .with(transfer_id: sameday_xfer.id)
        .exactly(:once)
        .on_queue(:low)
    end
  end

  context 'with a transfer ID' do
    it 'enqueues the job' do
      expect {
        described_class.perform_later(transfer_id: 1)
      }.to have_enqueued_job(described_class)
        .with(transfer_id: 1)
        .on_queue(:low)
    end

    it 'processes the risk assessment creation' do
      processor = Fraud::AssessTransferRisk.new(transfer: xfer)
      expect(processor).to receive(:eligible?).and_return true
      expect(processor).to receive(:external_key).and_return true
      expect(processor).to receive(:process).and_return true
      expect(Fraud::AssessTransferRisk).to receive(:new)
        .with(transfer: xfer)
        .and_return(processor)

      perform
    end

    it 'retries if the risk assessment fails' do
      processor = Fraud::AssessTransferRisk.new(transfer: xfer)
      expect(processor).to receive(:eligible?).and_return true
      expect(processor).to receive(:external_key).and_return true
      expect(processor).to receive(:process).and_return false
      expect(Fraud::AssessTransferRisk).to receive(:new)
        .with(transfer: xfer)
        .and_return(processor)

      expect { perform }.to raise_error(SafeJobRetryError)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
