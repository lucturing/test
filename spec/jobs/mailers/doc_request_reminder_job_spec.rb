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
      create :account_application,
             status: Treasury::Utils::MANUAL_REVIEW,
             person_application_ids: [dr.source.id]
    end
  end
  let!(:unsent) { create :documentation_request, :with_folder_id }
  let!(:sent) do
    create :documentation_request, :with_folder_id, sent_at: three_days_ago
  end
  let!(:completed) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago,
           completed_at: 1.day.ago
  end
  let!(:sent_yesterday) do
    create :documentation_request, :with_folder_id, sent_at: 1.day.ago
  end
  let!(:sent_last_week) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago - 1.week
  end
  let!(:reminder_sent) do
    create :documentation_request,
           :with_folder_id,
           sent_at: three_days_ago,
           reminder_sent_at: Date.current
  end

  context 'with a documentation request ID' do
    let(:api_response) { build :box_api_response }

    before do
      allow_any_instance_of(Vault::Adapters::Box).to receive(:get).and_return(
        api_response
      )
    end

    it 'resends the request email' do
      expect(Kyc::ManualReview::DocRequestReminder).to receive(:new)
        .with(sent)
        .and_call_original
      expect { perform[sent.id] }.to(
        change { sent.reload.reminder_sent_at }.from(nil)
      )
    end

    context 'with an API error' do
      let(:api_response) { build :box_api_response, status: 401 }

      it 'reenqueues the job' do
        Timecop.freeze do
          expect { perform[sent.id] }.to enqueue_job(described_class)
            .at(5.minutes.from_now)
            .with(id: sent.id, retry_count: 1)
            .on_queue(:low)
        end
      end

      context 'when retry count is exceeded' do
        let(:retry_count) { 6 }

        it 'creates an error log' do
          expect { perform[sent.id] }.to_not enqueue_job(described_class)
          expect(ErrorLog.last).to have_attributes(
            location: "#{described_class}#process",
            source: sent,
            message: 'Box API could not be reached successfully (status 401).',
            data: {
              'retry_count' => 6
            }
          )
        end
      end
    end

    context 'with a missing folder ID' do
      let!(:bad_req) { create :documentation_request, sent_at: three_days_ago }
      let!(:account_app) do
        create :account_application,
               status: Treasury::Utils::MANUAL_REVIEW,
               person_application_ids: [bad_req.source.id]
      end
      it 'creates an error log' do
        expect { perform[bad_req.id] }.to_not(
          change { bad_req.reload.reminder_sent_at }.from(nil)
        )
        expect(ErrorLog.last).to have_attributes(
          location: "#{described_class}#process",
          source: bad_req,
          message:
            "Folder ID is missing from DocumentationRequest #{bad_req.id}",
          data: {}
        )
      end
    end
  end

  context 'without a documentation request ID' do
    it 'enqueues jobs to resend doc requests' do
      expect { perform[nil] }.to enqueue_job(described_class)
        .with(id: sent.id)
        .with(id: sent_last_week.id)
        .exactly(:once)
        .on_queue(:low)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
