require 'rails_helper'

RSpec.describe Reviews::SendReviewRequestEmailsJob, type: :job do
  include ActiveJob::TestHelper

  let!(:user) { create(:user) }
  let!(:app_review_request) { create(:app_review_request, user_id: user.id) }

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  context 'with an id' do
    let!(:user) { create(:user) }
    let!(:app_review_request) { create(:app_review_request, user_id: user.id) }
    let(:perform) { described_class.new.perform(id: app_review_request.id) }

    it 'calls the app review requester service' do
      expect(Mailchimp::AppReviewRequester).to receive(:new)
        .with(user: user)
        .and_call_original
      perform
    end

    it 'does not call the requester service if the request has been processed' do
      app_review_request.update(processed_at: Time.current)
      expect(Mailchimp::AppReviewRequester).not_to receive(:new)
      perform
    end
  end

  context 'without an id' do
    it 'calls the app review requester service' do
      expect { perform }.to have_enqueued_job(described_class).with(
        id: app_review_request.id
      )
    end

    it 'does not call the requester service if the request has been processed' do
      app_review_request.update(processed_at: Time.current)
      expect(Mailchimp::AppReviewRequester).not_to receive(:new)
      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
