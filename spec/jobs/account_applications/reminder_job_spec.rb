require 'rails_helper'

RSpec.describe AccountApplications::ReminderJob, type: :job do
  include ActiveJob::TestHelper

  let!(:new_user) { create(:user) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    )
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
    let!(:completed_user) do
      create(
        :user,
        created_at: (5.days + 2.hours).ago,
        onboarding_status: 'pending_partner'
      )
    end
    let!(:incomplete_user) { create(:user, created_at: (5.days + 2.hours).ago) }
    let!(:denied_user) do
      create(
        :user,
        created_at: (5.days + 2.hours).ago,
        onboarding_status: 'completed'
      )
    end
    let!(:denied_app) do
      create(
        :account_application,
        user_ids: [denied_user.id],
        response: 'denied'
      )
    end

    it 'sends a reminder to each user who has not completed from 5 days ago' do
      mail_obj =
        Mailchimp::Journeys.new(
          user: incomplete_user,
          journey_name: 'finish_application_reminder_pt_2'
        )
      expect(mail_obj).to receive(:process)
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: incomplete_user,
        journey_name: 'finish_application_reminder_pt_2'
      ).and_return mail_obj
      described_class.new.send_five_day
    end
  end

  describe '#send_two_day' do
    let!(:completed_user) do
      create(
        :user,
        created_at: (2.days + 2.hours).ago,
        onboarding_status: 'pending_partner'
      )
    end
    let!(:incomplete_user) { create(:user, created_at: (2.days + 2.hours).ago) }
    let!(:denied_user) do
      create(
        :user,
        created_at: (2.days + 2.hours).ago,
        onboarding_status: 'completed'
      )
    end
    let!(:denied_app) do
      create(
        :account_application,
        user_ids: [denied_user.id],
        response: 'denied'
      )
    end
    it 'sends a reminder to each user who has not completed from 2 days ago' do
      mail_obj =
        Mailchimp::Journeys.new(
          user: incomplete_user,
          journey_name: 'finish_application_reminder_pt_1'
        )
      expect(mail_obj).to receive(:process)
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: incomplete_user,
        journey_name: 'finish_application_reminder_pt_1'
      ).and_return mail_obj
      described_class.new.send_two_day
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
