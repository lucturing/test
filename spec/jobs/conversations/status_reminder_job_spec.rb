require 'rails_helper'

RSpec.describe Conversations::StatusReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user) }
  let(:reminder_convo) do
    create(
      :conversation,
      reminder_date: Date.today,
      status: 'read',
      created_at: 2.days.ago.to_date,
      resolved_at: nil,
      code: Conversation::SUPPORT_CODE
    )
  end

  let(:remind_me_tomorrow) do
    create(
      :conversation,
      reminder_date: Date.tomorrow,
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

  context 'with a reminder date set to today' do
    it 'updates the conversation status to reminder' do
      expect(reminder_convo.status).to eq 'read'
      expect(reminder_convo.reminder_date).to eq Date.today
      perform
      expect(reminder_convo.reload.status).to eq 'reminder'
      expect(remind_me_tomorrow.reload.status).to eq 'read'
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
