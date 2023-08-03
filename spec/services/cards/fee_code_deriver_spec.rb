require 'rails_helper'

RSpec.describe Cards::FeeCodeDeriver do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:card) do
    create(:card, modality: 'physical', user: user, account: account)
  end
  let(:subject) { described_class.new(account: account, user: user) }
  before do
    allow(ENV).to receive(:fetch).with(
      'CHARGE_CARD_FEES',
      'false'
    ).and_return 'true'
  end
  describe '#fee_code' do
    context 'when the user has no cards for the account' do
      it 'returns the correct fee code' do
        Card.destroy_all
        expect(subject.fee_code).to eq 'free'
      end
    end

    context 'when the user has a card that is expiring' do
      before { card.update(expiration: 1.month.from_now.strftime('%m%y')) }

      it 'returns the correct fee code' do
        expect(subject.fee_code).to eq 'expiring_free'
      end

      it 'returns the correct fee code if the user has another active card' do
        create(
          :card,
          account: account,
          user: user,
          modality: 'physical',
          status: 'active'
        )
        expect(subject.fee_code).to eq 'active_replacement_fee'
      end
    end

    context 'when the user has a card that is past expired' do
      before { card.update(expiration: 1.month.ago.strftime('%m%y')) }

      it 'returns the correct fee code' do
        expect(subject.fee_code).to eq 'expiring_free'
      end
    end

    context 'when the user has a card that is not expiring' do
      it 'returns the correct fee code' do
        expect(subject.fee_code).to eq 'active_replacement_fee'
      end
    end
  end
end
