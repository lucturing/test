require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Referrals::ReferredReminder do
  let!(:user) { create :user, :with_partner, :with_account }
  let!(:referrer) { create(:user, :with_account) }
  let!(:account_team) { create :team, members: [user], accounts: user.accounts }
  let(:offer) { create :referral_offer, referred_payout_in_cents: 8_88 }
  let(:link) { create :referral_link, owner: referrer, referral_offer: offer }
  let(:account) { create :account }
  let(:log) do
    create :referral_log,
           :converted,
           referral_link: link,
           referred_account: account
  end
  let(:event) do
    build :activity_event,
          event: described_class::EVENT,
          user: user,
          meta: {
            id: log.id
          }
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'referred_reminder'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Reminder: $9 Cash Bonus Pending 💵' }
      let(:body) do
        "Don't forget to set up your direct deposit to get your referral bonus from #{referrer.first_name}"
      end
      let(:meta) { event.meta }
      let(:team) { account_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Reminder: $9 Cash Bonus Pending 💵' }
      let(:body) do
        "Don't forget to set up your direct deposit to get your referral bonus from #{referrer.first_name}"
      end
      let(:meta) do
        event.meta.merge(alert_id: alert.id, team_id: account_team.id)
      end
      let(:no_rollup) { true }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
