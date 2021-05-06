require 'rails_helper'

RSpec.describe Conversations::StatusUpdaterJob, type: :job do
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
  let(:comment) do
    create(:comment, conversation: convo, creator: user, body: 'hi')
  end

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    comment.update(created_at: 2.days.ago.to_date)
    assert_enqueued_jobs(1) { described_class.perform_later }
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'less than 2 days' do
    it 'safely fails' do
      comment.update(created_at: 1.days.ago.to_date)
      expect { perform }.to_not raise_error
    end
  end

  context '2 days or older' do
    it 'updates the conversation status to unread' do
      expect(convo.status).to_not eq(
                                    ::Conversation.statuses[
                                      'in progress unread'
                                    ]
                                  )
      comment.update(created_at: 2.days.ago.to_date)
      perform
      expect(convo.reload.status).to eq(
        ::Conversation.statuses['in progress unread']
      )
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
