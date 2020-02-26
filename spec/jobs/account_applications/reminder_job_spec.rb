require 'rails_helper'

RSpec.describe AccountApplications::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:app) { create(:account_application, user: user) }
  let(:incomplete_user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:denied_user) { create(:user, created_at: (5.days + 2.hours).ago) }
  let(:denied_app) { create(:account_application, user: user, response: 'denied') }
  let(:new_user) { create(:user) }

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect do
      described_class.perform_later
    end.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'sends a reminder to each user who has not completed between 5 and 6 days ago' do
    msg_delivery = AccountApplicationMailer.reminder(user)
    expect(msg_delivery).to receive(:deliver)
    expect(AccountApplicationMailer).to receive(:reminder).with(user).and_return msg_delivery
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
