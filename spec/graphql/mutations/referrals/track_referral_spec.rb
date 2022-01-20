require 'rails_helper'

describe Mutations::Referrals::TrackReferral do
  let(:offer) { create :referral_offer, referred_payout_in_cents: 300_00 }
  let(:user) { create :user }
  let!(:link) { create :referral_link, owner: user, referral_offer: offer }

  subject { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    context 'with a valid slug' do
      it 'creates a new ReferralLog'
      it 'returns the expected information'
    end

    context 'with a slug for a deactivated link'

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
