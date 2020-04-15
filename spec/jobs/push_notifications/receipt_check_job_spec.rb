require 'rails_helper'

RSpec.describe PushNotifications::ReceiptCheckJob, type: :job do
  include ActiveJob::TestHelper

  let!(:push_rollup) { create(:push_rollup) }
  let!(:log) { PushNotificationLog.create(payload: {}, response: {}, token: '', push_rollup: push_rollup) }
  subject(:job) { described_class.perform_later(id: log.id) }

  before do
    clear_enqueued_jobs
  end

  it 'queues the job' do
    job
    expect(
      ActiveJob::Base.queue_adapter.enqueued_jobs.select do |j|
        j[:job] == PushNotifications::ReceiptCheckJob
      end.count
    ).to eq 1
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'calls to the checker service' do
    expect_any_instance_of(PushNotifications::ReceiptChecker).to receive(:process)
    perform_enqueued_jobs { job }
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
