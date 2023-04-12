require 'rails_helper'

RSpec.describe AccountApplications::ManualReview::DocumentationNeededJob,
               type: :job do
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
        created_at: (2.days + 2.hours).ago,
        onboarding_status: 'pending_partner'
      )
    end
    let!(:incomplete_user) { create(:user, created_at: (2.days + 2.hours).ago) }
    let!(:manual_review_user) do
      create(
        :user,
        created_at: (2.days + 2.hours).ago,
        onboarding_status: 'completed'
      )
    end
    let!(:manual_review_app) do
      create(:account_application, status: 'manual_review').tap do |obj|
        obj.update(
          person_applications: [
            create(
              :person_application,
              user: manual_review_user,
              kyc_status: 'manual_review'
            )
          ]
        )
        obj
      end
    end

    it 'sends to user who owes docs 2 days after entering manual review' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        'pt_1' => 2.days.ago.beginning_of_day..2.days.ago.end_of_day
      )

      expect(job).to receive(:send_push)
        .with(
          push_part: 'pt_1',
          range: 2.days.ago.beginning_of_day..2.days.ago.end_of_day
        )
        .and_call_original
      job.perform
    end

    it 'sends to user who owes docs 5 days after entering manual review' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        'pt_2' => 5.days.ago.beginning_of_day..5.days.ago.end_of_day
      )

      expect(job).to receive(:send_push)
        .with(
          push_part: 'pt_2',
          range: 5.days.ago.beginning_of_day..5.days.ago.end_of_day
        )
        .and_call_original
      job.perform
    end

    it 'sends to user who owes docs 5 days after entering manual review' do
      job = described_class.new
      expect(job).to receive(:pushes).and_return(
        'pt_3' => 7.days.ago.beginning_of_day..7.days.ago.end_of_day
      )

      expect(job).to receive(:send_push)
        .with(
          push_part: 'pt_3',
          range: 7.days.ago.beginning_of_day..7.days.ago.end_of_day
        )
        .and_call_original
      job.perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
