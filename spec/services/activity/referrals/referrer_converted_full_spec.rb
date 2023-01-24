require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Referrals::ReferrerConvertedFull do
  let(:user) { create :user, :with_account }
  let(:referred) { create :user, :with_partner, :with_account }
  let(:partner) { referred.onboarding_partner }
  let(:account) { referred.accounts.first }
  let!(:account_team) { user.accounts.first.team }
  let(:offer) do
    create :referral_offer,
           referred_payout_in_cents: 20_00,
           referrer_payout_in_cents: 99_00
  end
  let(:link) { create :referral_link, referral_offer: offer, owner: user }
  let(:log) do
    create :referral_log,
           referred_user: referred,
           referred_account: account,
           referral_link: link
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
      expect(described_class::EVENT).to eq 'referral_referrer_converted_full'
    end
  end

  describe '#process' do
    it 'sends an email' do
      expect(ReferralMailer).to receive(:referrer_converted_full)
        .with(recipient: user, log: log)
        .and_return(double('mail', deliver: true))
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) do
        "Woohoo! #{referred.first_name} & #{referred.onboarding_partner.first_name} are set up on Zeta."
      end
      let(:body) do
        'Look out for a $99 referral bonus - landing in your account within a week 💸'
      end
      let(:meta) { event.meta }
      let(:team) { account_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) do
        "Woohoo! #{referred.first_name} & #{referred.onboarding_partner.first_name} are set up on Zeta."
      end
      let(:body) do
        'Look out for a $99 referral bonus - landing in your account within a week 💸'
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
