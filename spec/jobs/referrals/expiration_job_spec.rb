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
           converted_at: 5.days.ago,
           created_at: 31.days.ago,
           referral_offer: referral_offer
  end

  let!(:a_completed_impression) do
    create :referral_log,
           converted_at: 5.days.ago,
           converted_full_at: 2.days.ago,
           created_at: 32.days.ago,
           referral_offer: referral_offer
  end

  let!(:another_valid_log) do
    create :referral_log,
           created_at: 25.days.ago,
           referral_offer: referral_offer
  end

  let!(:a_valid_referral_log) do
    create :referral_log,
           created_at: 20.days.ago,
           referral_offer: referral_offer
  end

  let!(:another_valid_log) do
    create :referral_log, created_at: 5.days.ago, referral_offer: referral_offer
  end

  let!(:referral_offer) do
    create :referral_offer, day_limit_from_impression_to_conversion_trigger: 30
  end

  let(:perform) { described_class.new.perform }

  before { clear_enqueued_jobs }

  it 'queues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  it 'updates the timestamp on all expirated logs' do
    logs = [an_expired_referral_log, another_expired_referral_log]
    perform
    logs.map do |l|
      l.reload
      expect(l.expired_at).to_not eq nil
      expect(
        l.expired_reason
      ).to eq Referrals::ExpirationJob::IMPRESSION_EXPIRATION_DEFAULT
    end
  end

  it 'wont update logs where the expiration limit is still valid' do
    logs = [a_valid_referral_log, another_valid_log]
    perform
    logs.map do |l|
      l.reload
      expect(l.expired_at).to eq nil
      expect(l.expired_reason).to eq nil
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
