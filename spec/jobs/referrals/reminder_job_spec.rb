require 'rails_helper'

RSpec.describe Referrals::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:log_id) { nil }

  let!(:impression) { create :referral_log, :claimed, created_at: 20.days.ago }

  let!(:conversion) do
    create :referral_log, :converted, converted_at: 20.days.ago
  end

  let!(:affiliate_conversion) do
    create :referral_log,
           :converted,
           converted_at: 20.days.ago,
           referral_link: create(:referral_link, owner: create(:affiliate))
  end

  let!(:other_conversion) do
    create :referral_log, :converted, converted_at: 40.days.ago
  end

  let!(:ineligible_conversion) do
    create :referral_log, :converted, converted_at: 35.days.ago
  end

  let!(:full_conversion) do
    create :referral_log, :converted_full, converted_at: 20.days.ago
  end

  subject(:job) { described_class.new }
  before { clear_enqueued_jobs }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to enqueue_job(described_class)
      .on_queue(:low)
  end

  it 'creates an activity event for users related to eligible referral logs' do
    expect { subject.perform_now }.to(change { ActivityEvent.count }.by(4))
    expect(
      ActivityEvent
        .where(event: Activity::Referrals::ReferredReminder::EVENT)
        .pluck(:user_id)
    ).to(
      match_array(
        [
          *conversion.referred_account.user_ids,
          *other_conversion.referred_account.user_ids
        ]
      )
    )
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
