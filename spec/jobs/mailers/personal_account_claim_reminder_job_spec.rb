require 'rails_helper'

RSpec.describe Mailers::PersonalAccountClaimReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:user) { create :user }
  let!(:feature) { create :user_feature, name: UserFeature::PERSONAL_ACCOUNT }
  let(:perform) { ->(id) { described_class.new.perform(user_id: id) } }

  context 'with a user ID' do
    it 'sends the reminder email' do
      expect(PersonalAccountMailer).to receive(:allow_list_reminder)
        .with(user: user)
        .and_call_original

      perform[user.id]
    end
  end

  context 'without a user ID' do
    let!(:no_account_granted_5_days_ago) do
      create(:user).tap do |u|
        create(
          :user_feature_access,
          user: u,
          user_feature: feature,
          activated_at: 5.days.ago
        )
      end
    end
    let!(:no_account_no_access) do
      create(:user).tap do |u|
        create(
          :user_feature_access,
          user: u,
          user_feature: feature,
          activated_at: nil
        )
      end
    end
    let!(:no_account_granted_2_days_ago) do
      create(:user).tap do |u|
        create(
          :user_feature_access,
          user: u,
          user_feature: feature,
          activated_at: 2.days.ago
        )
      end
    end
    let!(:has_account_granted_5_days_ago) do
      create(:user).tap do |u|
        create(:account, :individual, owners: [u])
        create(
          :user_feature_access,
          user: u,
          user_feature: feature,
          activated_at: 5.days.ago
        )
      end
    end

    it 'enqueues jobs to send reminders to users who were granted access 5 days ago' do
      expect { perform[nil] }.to enqueue_job(described_class)
        .with(user_id: no_account_granted_5_days_ago.id)
        .exactly(:once)
        .on_queue(:low)
    end

    it 'does not send reminders for account applications that were not activated 5 days ago' do
      expect { perform[nil] }.to_not(
        enqueue_job(described_class)
          .with(user_id: no_account_no_access.id)
          .with(user_id: no_account_granted_2_days_ago.id)
          .with(user_id: has_account_granted_5_days_ago.id)
      )
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
