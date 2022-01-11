require 'rails_helper'

RSpec.describe Fraud::AssessTransferRiskJob, type: :job do
  include ActiveJob::TestHelper

  let(:xfer) { create :transfer }
  let(:perform) { described_class.new.perform(transfer_id: xfer.id) }

  it 'enqueues the job' do
    expect {
      described_class.perform_later(transfer_id: 1)
    }.to have_enqueued_job(described_class).with(transfer_id: 1).on_queue(:low)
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

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
