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

  describe '#perform' do
    it 'calls to deliver the mailers' do
      obj = described_class.new
      expect(obj).to receive(:send_five_day)
      expect(obj).to receive(:send_two_day)
      obj.perform
    end
  end

  describe '#send_five_day' do
    it 'sends a reminder to each user who has not completed from 5 days ago' do
      EmailLog.destroy_all
      expect(User).to receive(:where).with(
        created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day
      ).and_return([user])
      msg_delivery = AccountApplicationMailer.reminder(user)
      expect(msg_delivery).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:reminder).with(
        user
      ).and_return msg_delivery
      described_class.new.send_five_day
    end
  end

  describe '#send_two_day' do
    it 'sends a reminder to each user who has not completed from 2 days ago' do
      EmailLog.destroy_all
      expect(User).to receive(:where).with(
        created_at: 2.days.ago.beginning_of_day..2.days.ago.end_of_day
      ).and_return([user])
      msg_delivery = AccountApplicationMailer.first_reminder(user)
      expect(msg_delivery).to receive(:deliver)
      expect(AccountApplicationMailer).to receive(:first_reminder).with(
        user
      ).and_return msg_delivery
      described_class.new.send_two_day
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
