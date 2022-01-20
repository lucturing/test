require 'rails_helper'

describe Mutations::Referrals::TrackReferral do
  let(:offer) { create :referral_offer, referred_payout_in_cents: 300_00 }
  let(:user) { create :user }
  let!(:link) { create :referral_link, owner: user, referral_offer: offer }

  subject { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    context 'with a valid slug' do
      it 'creates a new ReferralLog' do
        expect { subject.resolve(slug: link.slug) }.to change {
          ReferralLog.count
        }
      end

      it 'returns the expected information' do
        expect(subject.resolve(slug: link.slug)).to have_attributes(
          referrer_name: user.first_name,
          referral_token: a_kind_of(String),
          referred_amount_in_cents: 30_000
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
end
