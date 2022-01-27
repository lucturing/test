require 'rails_helper'

RSpec.describe Referrals::ReferrerPayoutCalculator do
  let(:referrer) { create :user, :with_account }
  let(:referrer_account) { referrer.accounts.last }
  let(:offer) do
    create :referral_offer,
           max_referrer_payout_in_cents: 100_00,
           referrer_payout_in_cents: 25_00,
           referred_payout_in_cents: 10_00
  end
  let(:link) { create :referral_link, referral_offer: offer, owner: referrer }
  let(:log) do
    create :referral_log,
           converted_full_at: Time.current,
           referral_link: link,
           referrer_payout_in_cents: offer.referrer_payout_in_cents,
           referred_payout_in_cents: offer.referred_payout_in_cents
  end

  let!(:fees_account) { create :internal_account, key: 'funding-book-mirror' }

  subject { described_class.new(referral_log: log) }

  describe '#payout_in_cents & #payout_code' do
    context 'valid link; user has no other referral payouts' do
      it 'returns the amount specified on the log' do
        expect(subject.payout_in_cents).to eq 25_00
        expect(subject.payout_code).to eq ReferralLog::EARNED_STATUS
      end
    end

    context 'invalid link' do
      before { log.invalidate(reason: 'lol') }
      it 'returns 0' do
        expect(subject.payout_in_cents).to eq 0
        expect(subject.payout_code).to eq ReferralLog::INVALIDATED_STATUS
      end
    end

    context 'referrer maxed out already' do
      let!(:referral_payouts) do
        create_list(
          :internal_adjustment,
          4,
          amount_in_cents: 25_00,
          to: referrer_account,
          code: Referrals::Payout::REFERRER_CODE,
          processing_completed_at: 29.days.ago
        )
      end

      it 'returns 0' do
        expect(subject.payout_in_cents).to eq 0
        expect(subject.payout_code).to eq ReferralLog::MAXED_OUT_STATUS
      end
    end

    context 'referrer qualifies for a partial payout' do
      let!(:referral_payouts) do
        create(
          :internal_adjustment,
          amount_in_cents: 95_00,
          to: referrer_account,
          code: Referrals::Payout::REFERRER_CODE,
          processing_completed_at: 29.days.ago
        )
      end

      it 'returns the remainder of the cap' do
        expect(subject.payout_in_cents).to eq 5_00
        expect(subject.payout_code).to eq ReferralLog::PARTIAL_STATUS
      end
    end
  end
end
