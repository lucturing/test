require 'rails_helper'

RSpec.describe AccountApplications::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:app) { create(:account_application, user_ids: [user.id]) }
  let(:incomplete_user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:denied_user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:denied_app) do
    create(:account_application, user: user, response: 'denied')
  end
  let(:new_user) { create(:user) }

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'sends a reminder to each user who has not completed between 5 and 6 days ago' do
    Timecop.freeze do
      EmailLog.destroy_all
      expect(User).to receive(:where).with(created_at: 6.days.ago..5.days.ago)
        .and_return([user])
      expect(user).to receive_message_chain(:email_logs, :where).and_return []
      msg_delivery = AccountApplicationMailer.reminder(user)
      expect(msg_delivery).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:reminder).with(
        user
      ).and_return msg_delivery
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
