require 'rails_helper'

RSpec.describe BillPayments::CompleteTrackedJob, type: :job do
  include ActiveJob::TestHelper
  let(:perform) { described_class.new.perform }
  let(:bp) { create :bill_payment }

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
    expect(BillPayment).to receive(:enqueue_eligible_for_completion)
    perform
  end

  context 'with an ID' do
    it 'completes the BillPayment' do
      expect { described_class.perform_now(id: bp.id) }.to change {
          bp.reload.status
        }
        .from('pending')
        .to('completed')
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
