require 'rails_helper'

RSpec.describe Referrals::CreateAffiliate do
  let(:offer) { create :referral_offer }
  subject do
    described_class.new(name: 'Kevs Just Want to Have Fins', offer: offer)
  end

  describe '#process' do
    it 'creates an affiliate' do
      expect { subject.process }.to change { Affiliate.count }
      expect(Affiliate.last).to have_attributes(
        name: 'Kevs Just Want to Have Fins',
        default_slug: 'kevs-just-want-to-have-fins'
      )
    end

    it 'creates an active link for affiliate' do
      expect { subject.process }.to change { ReferralLink.count }

      expect(ReferralLink.last).to have_attributes(
        owner: a_kind_of(Affiliate),
        referral_offer: offer,
        slug: 'kevs-just-want-to-have-fins'
      )
    end

    context 'slug specified' do
      subject do
        described_class.new(
          name: 'Kevs Just Want to Have Fins',
          offer: offer,
          slug: 'Fins 4 Kev'
        )
      end
      it 'creates an affiliate' do
        expect { subject.process }.to change { Affiliate.count }
        expect(Affiliate.last).to have_attributes(
          name: 'Kevs Just Want to Have Fins',
          default_slug: 'fins-4-kev'
        )
      end

      it 'creates an active link for affiliate' do
        expect { subject.process }.to change { ReferralLink.count }

        expect(ReferralLink.last).to have_attributes(
          owner: a_kind_of(Affiliate),
          referral_offer: offer,
          slug: 'fins-4-kev'
        )
      end
    end
  end
end
