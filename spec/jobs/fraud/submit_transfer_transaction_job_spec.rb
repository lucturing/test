require 'rails_helper'

RSpec.describe Fraud::SubmitTransferTransactionJob, type: :job do
  include ActiveJob::TestHelper

  let(:tx) { create :tran }
  let(:perform) { described_class.new.perform(transaction_id: tx.id) }

  it 'enqueues the job' do
    expect {
      described_class.perform_later(transaction_id: 1)
    }.to have_enqueued_job(described_class)
      .with(transaction_id: 1)
      .on_queue(:low)
  end

  it 'submits tx info' do
    expect(Fraud::SubmitTransferTransaction).to receive(:new)
      .with(tran: tx, chargeback: false)
      .and_return(double(process: true))

    perform
  end

  it 'passes along chargeback arg' do
    expect(Fraud::SubmitTransferTransaction).to receive(:new)
      .with(tran: tx, chargeback: true)
      .and_return(double(process: true))

    described_class.new.perform(transaction_id: tx.id, chargeback: true)
  end

  it 'retries if the risk assessment fails' do
    expect(Fraud::SubmitTransferTransaction).to receive(:new)
      .with(tran: tx, chargeback: false)
      .and_return(double(process: false))

    expect { perform }.to raise_error(SafeJobRetryError)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
