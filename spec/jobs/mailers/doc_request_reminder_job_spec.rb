require 'rails_helper'

RSpec.describe Mailers::DocRequestReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:perform) { ->(id) { described_class.new.perform(id: id) } }
  let!(:unsent) { create :documentation_request, :with_folder_id }
  let!(:sent) do
    create :documentation_request, :with_folder_id, sent_at: 3.days.ago
  end
  let!(:completed) do
    create :documentation_request,
           :with_folder_id,
           sent_at: 3.days.ago,
           completed_at: 1.day.ago
  end
  let!(:sent_yesterday) do
    create :documentation_request, :with_folder_id, sent_at: 1.day.ago
  end
  let!(:reminder_sent) do
    create :documentation_request,
           :with_folder_id,
           sent_at: 3.days.ago,
           reminder_sent_at: Date.current
  end

  context 'with a documentation request ID' do
    before do
      allow_any_instance_of(Vault::Adapters::Box).to receive(:get).and_return(
        build :box_api_response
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
  end

  context 'without a documentation request ID' do
    it 'enqueues jobs to resend doc requests' do
      expect { perform[nil] }.to enqueue_job(described_class)
        .with(id: sent.id)
        .on_queue(:low)
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
