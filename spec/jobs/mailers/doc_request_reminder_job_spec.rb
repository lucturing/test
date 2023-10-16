require 'rails_helper'

RSpec.describe Mailers::DocRequestReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:retry_count) { 0 }
  let(:three_days_ago) { Date.current - 3.days }
  let(:perform) do
    ->(id) { described_class.new.perform(id: id, retry_count: retry_count) }
  end
  let!(:account_apps) do
    [
      unsent,
      sent,
      completed,
      sent_yesterday,
      sent_last_week,
      reminder_sent
    ].map do |dr|
      obj =
        create :account_application,
               status: Treasury::Utils::MANUAL_REVIEW,
               send_manual_review_reminders_on: Date.current
      obj.update(person_applications: [dr.source])
      obj
    end + [
      create(
        :account_application,
        status: Treasury::Utils::MANUAL_REVIEW,
        send_manual_review_reminders_on: 7.days.ago
      ).tap do |obj|
        obj.update(person_applications: [reminded_last_week.source])
        obj
      end
    ]
  end
  let!(:unsent) do
    create :documentation_request,
           :with_folder_id,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:sent) do
    create :documentation_request,
           :with_folder_id,
           file_request_link: 'http://www.cats.com',
           sent_at: three_days_ago,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:completed) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago,
           completed_at: 1.day.ago,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:sent_yesterday) do
    create :documentation_request,
           :with_folder_id,
           sent_at: 1.day.ago,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:sent_last_week) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago - 1.week,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:reminded_last_week) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago - 1.week,
           source: create(:person_application, awaiting_documentation: true)
  end
  let!(:reminder_sent) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago,
           reminder_sent_at: Date.current,
           source: create(:person_application, awaiting_documentation: true)
  end

  context 'with a documentation request ID' do
    let(:api_response) { build :box_api_response }
    let(:app) { sent.source.account_applications.last }

    before do
      allow_any_instance_of(Vault::Adapters::Box).to receive(:get).and_return(
        api_response
      )
    end

    it 'resends the request email' do
      expect(Kyc::ManualReview::DocRequestReminder).to receive(:new)
        .with(account_application: app)
        .and_call_original
      expect { perform[app.id] }.to(
        change { sent.reload.reminder_sent_at }.from(nil)
      )
    end

    context 'with an API error' do
      let(:api_response) { build :box_api_response, status: 401 }

      it 'reenqueues the job' do
        Timecop.freeze do
          expect { perform[app.id] }.to enqueue_job(described_class)
            .at(5.minutes.from_now)
            .with(id: app.id, retry_count: 1)
            .on_queue(:low)
        end
      end

      context 'when retry count is exceeded' do
        let(:retry_count) { 6 }

        it 'creates an error log' do
          expect { perform[app.id] }.to_not enqueue_job(described_class)
          expect(ErrorLog.last).to have_attributes(
            location: "#{described_class}#process",
            source: app,
            message:
              'Box API could not be reached successfully (status 401; response {}).',
            data: {
              'retry_count' => 6
            }
          )
        end
      end
    end

    context 'with a missing folder ID' do
      let!(:bad_req) do
        create :documentation_request,
               sent_at: three_days_ago,
               source: create(:person_application, awaiting_documentation: true)
      end
      let!(:app) do
        obj =
          create :account_application, status: Treasury::Utils::MANUAL_REVIEW
        obj.update(person_applications: [bad_req.source])
        obj
      end
      it 'creates an error log' do
        expect { perform[app.id] }.to_not(
          change { bad_req.reload.reminder_sent_at }.from(nil)
        )
        expect(ErrorLog.last).to have_attributes(
          location: "#{described_class}#process",
          source: app,
          message: 'Folder ID is missing',
          data: {}
        )
      end
    end
  end

  context 'without a documentation request ID' do
    let!(:send_reminder_tomorrow) do
      create :documentation_request,
             :with_folder_id,
             sent_at: three_days_ago,
             source: create(:person_application, awaiting_documentation: true)
    end
    let!(:app) do
      obj =
        create :account_application,
               status: Treasury::Utils::MANUAL_REVIEW,
               send_manual_review_reminders_on: 1.day.from_now
      obj.update(person_applications: [send_reminder_tomorrow.source])
      obj
    end

    it 'enqueues jobs to resend doc requests w/a reminder date of today or 7 days in the past' do
      expect { perform[nil] }.to enqueue_job(described_class)
        .with(id: unsent.source.account_applications.last.id)
        .with(id: sent.source.account_applications.last.id)
        .with(id: completed.source.account_applications.last.id)
        .with(id: sent_yesterday.source.account_applications.last.id)
        .with(id: sent_last_week.source.account_applications.last.id)
        .with(id: reminder_sent.source.account_applications.last.id)
        .with(id: reminded_last_week.source.account_applications.last.id)
        .exactly(:once)
        .on_queue(:low)
    end

    it 'does not send reminders for account applications with a reminder date that is not today' do
      expect { perform[nil] }.to_not(
        enqueue_job(described_class).with(
          id: send_reminder_tomorrow.source.account_applications.last.id
        )
      )
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
