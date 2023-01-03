require 'rails_helper'

RSpec.describe Bills::EnsureUpcomingPaymentsJob, type: :job do
  include ActiveJob::TestHelper
  let!(:bill) { create :bill }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  context 'with a bill ID' do
    before { allow(Bill).to receive(:find_by).with(id: bill.id) { bill } }

    it 'calls the right method on the bill' do
      expect(bill).to receive(:create_upcoming_payments)
      described_class.perform_now(bill_id: bill.id)
    end
  end

  context 'no bill ID' do
    it 'calls the right method on the Bill class' do
      expect(Bill).to receive(:enqueue_future_payment_creation)
      described_class.perform_now
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
