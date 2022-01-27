require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Referrals::ReferralConverted do
  let!(:user) { create(:user, :with_account) }
  let!(:account_team) { create :team, members: [user], accounts: user.accounts }
  let(:link) { create :referral_link, owner: user }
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
      expect(described_class::EVENT).to eq 'referral_converted'
    end
  end

  describe '#process' do
    it 'sends an email' do
      expect(ReferralMailer).to receive(:converted)
        .with(recipient: user, log: log)
        .and_return(double('mail', deliver: true))
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) do
        "🙌 #{account.users.first.first_name} & #{account.users.last.first_name} just signed up using your link."
      end
      let(:body) do
        "Stay tuned! You'll get your referral bonus once they finish setting up their account and direct deposit."
      end
      let(:meta) { event.meta }
      let(:team) { account_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { "🙌 #{log.referred_name} just signed up using your link." }
      let(:body) do
        "Stay tuned! You'll get your referral bonus once they finish setting up their account and direct deposit."
      end
      let(:meta) do
        event.meta.merge(alert_id: alert.id, team_id: account_team.id)
      end
      let(:no_rollup) { true }
    end

    it 'returns false if the user has already been notified about this referral' do
      create(
        :activity_event,
        event: described_class::EVENT,
        user: user,
        processed_at: Time.current,
        meta: {
          id: log.id
        }
      )
      expect(ReferralMailer).to_not receive(:converted)
      expect { subject.process }.to_not(
        change { [Alert.count, PushEvent.count] }
      )
    end

    # it_behaves_like 'it creates a todo alert' do
    #   let(:cta) { 'Refer more friends' }
    # end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
