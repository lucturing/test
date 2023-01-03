require 'rails_helper'

RSpec.describe Cards::SentReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cir) do
    CardIssueRecord.create(
      user: user,
      account: account,
      idempotency_key: '1234'
    )
  end
  let(:cir2) do
    CardIssueRecord.create(
      user: user,
      account: account,
      idempotency_key: '12345'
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

  it 'sends a reminder to each user who has a card issue record from 7 days ago' do
    cir.update(processed_at: 7.days.ago)
    cir2.update(processed_at: 6.days.ago)
    mail_obj = CardMailer.sent_reminder(user: user)
    expect(mail_obj).to receive(:deliver).exactly(1).times
    expect(CardMailer).to receive(:sent_reminder)
      .with(user: user)
      .exactly(1)
      .times.and_return mail_obj
    perform
  end

  it 'does not send a reminder if the card issue record is not 7 days old' do
    cir.update(processed_at: 3.days.ago)
    mail_obj = CardMailer.sent_reminder(user: user)
    expect(CardMailer).to_not receive(:sent_reminder)
    expect(mail_obj).to_not receive(:deliver)
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
