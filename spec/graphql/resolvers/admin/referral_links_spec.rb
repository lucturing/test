require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::ReferralLinks do
  let!(:user) { create(:user) }
  let!(:another_user) { create(:user) }
  let!(:a_third_user) { create(:user) }

  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end

  let!(:referral) { create(:referral_link, owner: user) }
  let(:not_my_referral) { create(:referral_link, owner: another_user) }

  describe '#resolve' do
    context 'without an authentiated admin' do
      it 'returns nil' do
        expect(
          described_class
            .new(object: nil, field: nil, context: {})
            .resolve(id: user.id)
        ).to eq nil
      end
    end

    context 'with an authenticated admin' do
      it 'returns referral links belonging to the user id' do
        response = subject.resolve(id: user.id)
        expect(response).to eq [referral]
        expect(response).to_not eq [not_my_referral]
      end

      it 'returns nil if a user cannot be found by id' do
        expect(subject.resolve(id: 1234)).to eq nil
      end

      it 'returns an empty collection if the user has no referral links' do
        expect(subject.resolve(id: a_third_user.id)).to eq []
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminReferralLinks($id: ID!) {
          adminReferralLinks(id: $id) {
            id
            adminNote
            cardBackgroundColor
            cardCtaCopy
            cardDescription
            cardImageUrl
            cardTextColor
            cardTitle
            code
            createdAt
            consumedAt
            deactivatedAt
            flagLevel
            flaggedAt
            lastSnoozedAt
            maxPayoutInCents
            ownerId
            ownerType
            previouslyFlaggedAt
            referralLogs {
              id
            }
            referralOffer {
              id
            }
            referrerPayoutInCents
            shareUrl
            slug
            snoozeUntil
            updatedAt
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { id: user.id }, context: context)
    end

    it 'should return the expected response' do
      expect(response.data['adminReferralLinks']).to eq (
           [
             {
               'adminNote' => nil,
               'cardBackgroundColor' => referral.card_background_color,
               'cardCtaCopy' => nil,
               'cardDescription' => referral.card_description,
               'cardImageUrl' => nil,
               'cardTextColor' => nil,
               'cardTitle' => nil,
               'code' => referral.code,
               'createdAt' => referral.created_at.iso8601,
               'consumedAt' => nil,
               'deactivatedAt' => nil,
               'flaggedAt' => nil,
               'flagLevel' => nil,
               'id' => referral.id.to_s,
               'lastSnoozedAt' => nil,
               'maxPayoutInCents' => referral.max_referrer_payout_in_cents,
               'ownerId' => user.id.to_s,
               'ownerType' => 'User',
               'previouslyFlaggedAt' => nil,
               'referralLogs' => [],
               'referralOffer' => {
                 'id' => referral.referral_offer.id.to_s
               },
               'referrerPayoutInCents' => referral.referrer_payout_in_cents,
               'shareUrl' => referral.share_url,
               'slug' => referral.slug.to_s,
               'snoozeUntil' => nil,
               'updatedAt' => referral.updated_at.iso8601
             }
           ]
         )
    end
  end
end
