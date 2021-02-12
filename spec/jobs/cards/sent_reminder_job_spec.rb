require 'rails_helper'

RSpec.describe Cards::SentReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cir) do
    CardIssueRecord.create(
      user: user, account: account, idempotency_key: '1234'
    )
  end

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

  it 'sends a reminder to each user who has a card issue record from 5 days ago' do
    cir.update(processed_at: 5.days.ago)
    mail_obj = CardMailer.sent_reminder(user: user)
    expect(mail_obj).to receive(:deliver).exactly(1).times
    expect(CardMailer).to receive(:sent_reminder).exactly(1)
      .times.and_return mail_obj
    perform
  end

  it 'wont send a reminder if there are no 5 day old card issue record' do
    mail_obj = CardMailer.sent_reminder(user: user)
    expect(mail_obj).to receive(:deliver).exactly(0).times
    expect(CardMailer).to receive(:sent_reminder).exactly(0).times
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
