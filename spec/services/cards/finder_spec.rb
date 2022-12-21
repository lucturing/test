require 'rails_helper'

RSpec.describe Cards::Finder, :include_vault_client do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:subject) do
    described_class.new(
      user_ids: [user.id],
      filter: 'all',
      account_id: account.id
    )
  end

  let(:account_dos) { create(:account, owners: [user]) }

  describe '#find' do
    let!(:card) do
      create(
        :card,
        account: account,
        user: user,
        status: 'active',
        tp_id: 'abc123',
        bank_client: 'fbo'
      )
    end

    let!(:card_dos) do
      create(
        :card,
        account: account_dos,
        user: user,
        status: 'active',
        tp_id: 'abc345',
        bank_client: 'fbo'
      )
    end

    it 'returns cards associated with that user id' do
      expect(
        described_class.new(user_ids: [user.id], filter: 'all').find
      ).to include(card, card_dos)
    end

    it 'returns cards associated with a specific account belonging to a user' do
      expect(
        described_class.new(
          user_ids: [user.id],
          filter: 'all',
          account_id: account.id
        ).find
      ).to eq([card])
    end

    context 'filtering' do
      it 'returns all cards' do
        expect(
          described_class.new(user_ids: [user.id], filter: 'all').find
        ).to include(card, card_dos)
      end

      it 'returns active cards' do
        expect(
          described_class.new(user_ids: [user.id], filter: 'active').find
        ).to eq([card, card_dos])
      end

      it 'returns suspended cards' do
        card.update(status: 'suspended')
        expect(
          described_class.new(user_ids: [user.id], filter: 'suspended').find
        ).to eq([card])
      end

      it 'returns unactivated cards' do
        card.update(status: 'unactivated')
        expect(
          described_class.new(user_ids: [user.id], filter: 'unactivated').find
        ).to eq([card])
      end

      it 'returns terminated cards' do
        card.update(status: 'terminated')
        expect(
          described_class.new(user_ids: [user.id], filter: 'terminated').find
        ).to eq([card])
      end
    end
  end
end
