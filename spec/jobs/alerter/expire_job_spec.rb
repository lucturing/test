require 'rails_helper'

RSpec.describe Alerter::ExpireJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect do
      described_class.perform_later
    end.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'queries all user alerts that need expired and updates them' do
    Timecop.freeze do
      t = Time.now.utc
      expect(t).to receive(:utc).and_return t
      expect(Time).to receive(:now).at_least(1).times.and_return t
      expect(Alert).to receive_message_chain(:to_expire, :update_all).with(expired_at: t)
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
