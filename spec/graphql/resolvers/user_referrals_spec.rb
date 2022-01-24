require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::UserReferrals do
  let_it_be(:user) { create(:user, :with_partner) }
  let_it_be(:partner) { user.partner }
  let_it_be(:claimed_referral) do
    create :referral_log, :claimed, referrer: user
  end
  let_it_be(:converted_referral) do
    create :referral_log, :converted, referrer: user
  end
  let_it_be(:partner_fully_converted_referral) do
    create :referral_log,
           :converted_full,
           referrer: partner,
           referrer_payout_transaction: (create :tran, amount_in_cents: 25_00)
  end
  let_it_be(:partner_expired_referral) do
    create :referral_log, :converted, :expired, referrer: partner
  end
  let_it_be(:invalid_referral) do
    create :referral_log, :invalid, referrer: user
  end
  let_it_be(:deactivated_link) do
    create :referral_link, :deactivated, owner: user
  end
  let_it_be(:deactivated_log) do
    create :referral_log, :converted_full, referral_link: deactivated_link
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns active referrals a user or their partner has' do
        expect(subject.resolve.to_a).to contain_exactly(
          claimed_referral,
          converted_referral,
          partner_fully_converted_referral,
          partner_expired_referral
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query userReferrals {
          userReferrals {
            id
            status
            referredName
            referredPayoutInCents
            referrerPayoutInCents
            createdAt
            payoutCancellationReason
            transaction {
              id
            }
          }
        }
      GRAPHQL

    let(:response) { query(query_string, variables: {}, context: context) }
    it 'should return the expected response' do
      expect(response.data['userReferrals']).to contain_exactly(
        {
          id: claimed_referral.id.to_s,
          status: ReferralLog::PENDING_STATUS,
          referredName: claimed_referral.referred_user.first_name,
          referredPayoutInCents:
            claimed_referral.referral_offer.referred_payout_in_cents,
          referrerPayoutInCents:
            claimed_referral.referral_offer.referrer_payout_in_cents,
          payoutCancellationReason: claimed_referral.payout_cancellation_reason,
          createdAt: claimed_referral.created_at.to_date.iso8601,
          transaction: nil
        }.stringify_keys,
        {
          id: converted_referral.id.to_s,
          status: ReferralLog::PENDING_STATUS,
          referredName: converted_referral.referred_user.first_name,
          referredPayoutInCents:
            converted_referral.referral_offer.referred_payout_in_cents,
          referrerPayoutInCents:
            converted_referral.referral_offer.referrer_payout_in_cents,
          payoutCancellationReason:
            converted_referral.payout_cancellation_reason,
          createdAt: converted_referral.created_at.to_date.iso8601,
          transaction: nil
        }.stringify_keys,
        {
          id: partner_fully_converted_referral.id.to_s,
          status: ReferralLog::EARNED_STATUS,
          referredName:
            partner_fully_converted_referral.referred_user.first_name,
          referredPayoutInCents:
            partner_fully_converted_referral.referral_offer
              .referred_payout_in_cents,
          referrerPayoutInCents:
            partner_fully_converted_referral.referral_offer
              .referrer_payout_in_cents,
          payoutCancellationReason:
            partner_fully_converted_referral.payout_cancellation_reason,
          createdAt:
            partner_fully_converted_referral.created_at.to_date.iso8601,
          transaction: {
            'id' =>
              partner_fully_converted_referral.referrer_payout_transaction.id
                .to_s
          }
        }.stringify_keys,
        {
          id: partner_expired_referral.id.to_s,
          status: ReferralLog::EXPIRED_STATUS,
          referredName: partner_expired_referral.referred_user.first_name,
          referredPayoutInCents:
            partner_expired_referral.referral_offer.referred_payout_in_cents,
          referrerPayoutInCents:
            partner_expired_referral.referral_offer.referrer_payout_in_cents,
          payoutCancellationReason:
            partner_expired_referral.payout_cancellation_reason,
          createdAt: partner_expired_referral.created_at.to_date.iso8601,
          transaction: nil
        }.stringify_keys
      )
    end
  end
end
