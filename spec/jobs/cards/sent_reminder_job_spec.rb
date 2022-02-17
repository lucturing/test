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

  it 'sends a reminder to each user who has a card issue record from 5 days ago' do
    cir.update(processed_at: 5.days.ago)
    cir2.update(processed_at: 6.days.ago)
    mail_obj =
      Mailchimp::Journeys.new(user: user, journey_name: 'card_sent_reminder')
    expect(mail_obj).to receive(:process).exactly(1).times
    expect(Mailchimp::Journeys).to receive(:new)
      .with(user: user, journey_name: 'card_sent_reminder')
      .exactly(1)
      .times.and_return mail_obj
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
