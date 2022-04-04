require 'rails_helper'

RSpec.describe Fraud::SubmitTransferJob, type: :job do
  include ActiveJob::TestHelper

  let(:tx) { create :tran, transfer: create(:transfer) }
  let(:perform) { described_class.new.perform(transfer_id: tx.transfer.id) }

  it 'enqueues the job' do
    expect {
      described_class.perform_later(transfer_id: 1)
    }.to have_enqueued_job(described_class).with(transfer_id: 1).on_queue(:low)
  end

  it 'submits tx info' do
    expect(Fraud::SubmitTransferFeedback).to receive(:new)
      .with(transfer: tx.transfer, chargeback: false, canceled: false)
      .and_return(double(process: true))

    perform
  end

  it 'passes along chargeback arg' do
    expect(Fraud::SubmitTransferFeedback).to receive(:new)
      .with(transfer: tx.transfer, chargeback: true, canceled: false)
      .and_return(double(process: true))

    described_class.new.perform(transfer_id: tx.transfer.id, chargeback: true)
  end

  it 'retries if the risk assessment fails' do
    expect(Fraud::SubmitTransferFeedback).to receive(:new)
      .with(transfer: tx.transfer, chargeback: false, canceled: false)
      .and_return(double(process: false))

    expect { perform }.to raise_error(SafeJobRetryError)
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
