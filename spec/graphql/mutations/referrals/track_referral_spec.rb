require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Referrals::TrackReferral do
  let(:offer) { create :referral_offer, referred_payout_in_cents: 300_00 }
  let(:user) { create :user }
  let!(:link) { create :referral_link, owner: user, referral_offer: offer }

  subject do
    described_class.new(object: nil, context: { cookies: {} }, field: nil)
  end

  describe '#resolve' do
    context 'with an existing token' do
      let!(:existing) do
        create :referral_log, referral_link: link, token: 'tokeneroni'
      end

      it 'returns the log associated with the recent impression' do
        result =
          described_class
            .new(
              object: nil,
              context: {
                cookies: {
                  'ZJCReferrerToken' => 'tokeneroni'
                }
              },
              field: nil
            )
            .resolve(slug: link.slug)

        expect(result).to have_attributes(
          referrer_name: existing.referral_link.owner.first_name,
          referral_token: 'tokeneroni',
          referred_amount_in_cents:
            existing.referral_offer.referred_payout_in_cents,
          referrer_type: 'User'
        )
      end

      context 'slug is not for specified referral offer' do
        it 'returns errors' do
          expect(
            subject.resolve(
              slug: link.slug,
              offer_code: ReferralOffer::SOLO_PASS
            )
          ).to have_attributes(
            errors: [
              {
                message: 'Could not be found',
                path: %w[attributes referralLink]
              }
            ]
          )
        end
      end

      context 'cookie token is for a different referral link' do
        it 'returns a new log' do
          result = subject.resolve(slug: link.slug)
          expect(result).to have_attributes(
            referrer_name: user.first_name,
            referral_token: a_kind_of(String),
            referred_amount_in_cents: 30_000,
            referrer_type: 'User'
          )
          expect(result.referral_token).to_not eq(existing.token)
        end
      end

      context 'no valid slug, but a valid cookie' do
        it 'returns the log associated with the recent impression' do
          result =
            described_class
              .new(
                object: nil,
                context: {
                  cookies: {
                    'ZJCReferrerToken' => 'tokeneroni'
                  }
                },
                field: nil
              )
              .resolve(slug: '')

          expect(result).to have_attributes(
            referrer_name: existing.referral_link.owner.first_name,
            referral_token: 'tokeneroni',
            referred_amount_in_cents:
              existing.referral_offer.referred_payout_in_cents,
            referrer_type: 'User'
          )
        end
      end
    end

    context 'with a valid slug for a users link' do
      it 'creates a new ReferralLog' do
        expect { subject.resolve(slug: link.slug) }.to change {
          ReferralLog.count
        }
      end

      it 'returns the expected information' do
        expect(subject.resolve(slug: link.slug)).to have_attributes(
          referrer_name: user.first_name,
          referral_token: a_kind_of(String),
          referred_amount_in_cents: 30_000,
          referrer_type: 'User'
        )
      end
    end

    context 'with a valid slug for an affiliate link' do
      let(:affiliate) { create :affiliate }
      let!(:link) do
        create :referral_link, owner: affiliate, referral_offer: offer
      end
      it 'creates a new ReferralLog' do
        expect { subject.resolve(slug: link.slug) }.to change {
          ReferralLog.count
        }
      end

      it 'returns the expected information' do
        expect(subject.resolve(slug: link.slug)).to have_attributes(
          referrer_name: affiliate.name,
          referral_token: a_kind_of(String),
          referred_amount_in_cents: 30_000,
          referrer_type: 'Affiliate'
        )
      end
    end

    context 'with a slug for a deactivated link' do
      let!(:link) do
        create :referral_link,
               owner: user,
               referral_offer: offer,
               deactivated_at: Time.current
      end

      it 'returns errors' do
        expect(subject.resolve(slug: link.slug)).to have_attributes(
          errors: [{ message: 'Is invalid', path: %w[attributes referralLink] }]
        )
      end
    end

    context 'with a slug for a consumed link' do
      let!(:link) do
        create :referral_link,
               owner: user,
               referral_offer: offer,
               consumed_at: Time.current
      end

      it 'returns errors' do
        expect(subject.resolve(slug: link.slug)).to have_attributes(
          errors: [{ message: 'Is invalid', path: %w[attributes referralLink] }]
        )
      end
    end

    context 'with a nonexistent slug' do
      it 'returns errors' do
        expect(subject.resolve(slug: 'markov-bo-barkov')).to have_attributes(
          errors: [
            { message: 'Could not be found', path: %w[attributes referralLink] }
          ]
        )
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<~GRAPHQL }
      mutation trackReferral($input: TrackReferralInput!) {
        trackReferral(input: $input) {
          referrerName
          referralToken
          referredAmountInCents
          errors {
            path
            message
          }
          referrerType
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            slug: link.slug
          }
        },
        context: {
          cookies: {}
        }
      )
    end

    before { allow(SecureRandom).to receive(:uuid).and_return('a-valid-uuid') }

    it 'should return the expected response' do
      expect(response.data).to eq(
        {
          trackReferral: {
            referrerName: user.first_name,
            referralToken: 'a-valid-uuid',
            referredAmountInCents: 30_000,
            referrerType: 'User',
            errors: []
          }
        }.as_json
      )
    end
  end
end
