require 'rails_helper'

RSpec.describe Users::AdminCelebratoryNotifJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) { described_class.new.perform(count: 10) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'sends a notif' do
    notif_msg =
      'The Zeta team is on 🔥! We just acquired 10 couples today for Joint Card'
    expect(SlackNotifier).to receive(:send).with(notif_msg, user_activity: true)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
