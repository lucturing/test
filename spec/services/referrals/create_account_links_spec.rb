require 'rails_helper'

RSpec.describe Referrals::CreateAccountLinks do
  let!(:account) { create :account }

  subject { described_class.new(account: account) }

  describe '#process' do
    let!(:active_offer) do
      create :referral_offer, code: ::ReferralOffer::DEFAULT
    end

    it 'generates referral links for each user' do
      expect { subject.process }.to(
        change do
          account.users.map { |u| u.reload.active_referral_link&.share_url }
        end.from([nil, nil])
      )
      expect(ReferralLink.count).to eq 2
    end

    context 'no offers' do
      let!(:active_offer) { nil }

      it 'creates no links' do
        expect { subject.process }.to_not(change { ReferralLink.count })
      end
    end
  end
end
