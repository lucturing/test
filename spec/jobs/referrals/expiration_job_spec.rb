require 'rails_helper'

RSpec.describe Referrals::ExpirationJob, type: :job do
  include ActiveJob::TestHelper

  let!(:an_expired_referral_log) do
    create :referral_log,
           created_at: 31.days.ago,
           referral_offer: referral_offer
  end

  let!(:another_expired_referral_log) do
    create :referral_log,
           created_at: 31.days.ago,
           referral_offer: referral_offer
  end

  let!(:a_valid_referral_log) do
    create :referral_log,
           created_at: 20.days.ago,
           referral_offer: referral_offer
  end

  let!(:referral_offer) do
    create :referral_offer, day_limit_from_conversion_to_payout: 30
  end

  let!(:log) do
    create :referral_log,
           referral_link: create(:referral_link),
           referral_offer: referral_offer
  end

  let(:perform) { described_class.new.perform }

  before { clear_enqueued_jobs }

  it 'queues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  it 'updates the timestamp on all expirated logs' do
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
