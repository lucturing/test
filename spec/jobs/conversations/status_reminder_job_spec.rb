require 'rails_helper'

RSpec.describe Conversations::StatusReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:convo) do
    create(
      :conversation,
      status: 'read',
      created_at: 2.days.ago.to_date,
      resolved_at: nil,
      code: Conversation::SUPPORT_CODE
    )
  end

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    assert_enqueued_jobs(1) { described_class.perform_later }
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
