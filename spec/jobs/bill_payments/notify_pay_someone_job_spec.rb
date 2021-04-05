require 'rails_helper'

RSpec.describe BillPayments::NotifyPaySomeoneJob, type: :job do
  include ActiveJob::TestHelper
  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'triggers enqueuing' do
    expect(BillPayment).to receive(:enqueue_pay_someone_notifications)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
