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
      create(:account_application, status: 'denied').tap do |obj|
        obj.update(
          person_applications: [
            create(:person_application, user: denied_user, kyc_status: 'denied')
          ]
        )
        obj
      end
    end

    it 'sends a reminder to each user who has not completed from 2 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_1' =>
            2.days.ago.beginning_of_day..2.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_1',
        range: 2.days.ago.beginning_of_day..2.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 5 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_2' =>
            5.days.ago.beginning_of_day..5.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_2',
        range: 5.days.ago.beginning_of_day..5.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 10 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_3' =>
            10.days.ago.beginning_of_day..10.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_3',
        range: 10.days.ago.beginning_of_day..10.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 20 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_4' =>
            20.days.ago.beginning_of_day..20.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_4',
        range: 20.days.ago.beginning_of_day..20.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 30 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_5' =>
            30.days.ago.beginning_of_day..30.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_5',
        range: 30.days.ago.beginning_of_day..30.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 60 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_6' =>
            60.days.ago.beginning_of_day..60.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_6',
        range: 60.days.ago.beginning_of_day..60.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 90 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_7' =>
            90.days.ago.beginning_of_day..90.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_7',
        range: 90.days.ago.beginning_of_day..90.days.ago.end_of_day
      )
      job.perform
    end

    it 'sends a reminder to each user who has not completed from 120 days ago' do
      job = described_class.new
      expect(job).to receive(:cases).and_return(
        {
          'finish_application_reminder_pt_8' =>
            90.days.ago.beginning_of_day..90.days.ago.end_of_day
        }
      )
      expect(job).to receive(:send_journey).with(
        journey: 'finish_application_reminder_pt_8',
        range: 90.days.ago.beginning_of_day..90.days.ago.end_of_day
      )
      job.perform
    end

    it 'creates an activity for each user who has not completed from 3 days ago' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        { 'pt_1' => 3.days.ago.beginning_of_day..3.days.ago.end_of_day }
      )
      expect(job).to receive(:send_push).with(
        push_part: 'pt_1',
        range: 3.days.ago.beginning_of_day..3.days.ago.end_of_day
      )
      job.perform
    end

    it 'creates an activity for each user who has not completed from 8 days ago' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        { 'pt_2' => 8.days.ago.beginning_of_day..8.days.ago.end_of_day }
      )
      expect(job).to receive(:send_push).with(
        push_part: 'pt_2',
        range: 8.days.ago.beginning_of_day..8.days.ago.end_of_day
      )
      job.perform
    end

    it 'creates an activity for each user who has not completed from 14 days ago' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        { 'pt_3' => 14.days.ago.beginning_of_day..14.days.ago.end_of_day }
      )
      expect(job).to receive(:send_push).with(
        push_part: 'pt_3',
        range: 14.days.ago.beginning_of_day..14.days.ago.end_of_day
      )
      job.perform
    end

    it 'creates an activity for each user who has not completed from 45 days ago' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        { 'pt_4' => 45.days.ago.beginning_of_day..45.days.ago.end_of_day }
      )
      expect(job).to receive(:send_push).with(
        push_part: 'pt_4',
        range: 45.days.ago.beginning_of_day..45.days.ago.end_of_day
      )
      job.perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
