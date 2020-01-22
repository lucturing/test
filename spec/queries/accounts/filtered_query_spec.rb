
require 'rails_helper'

RSpec.describe Accounts::FilteredQuery do
  let(:user) { create(:user) }

  describe '#new' do
    it 'expects a user argument' do
      expect{ described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#accounts' do
    let!(:account) { create(:account, user: user) }
    subject { described_class.new(user: user) }

    context 'without a partner' do
      it 'returns the user account' do
        expect(subject.accounts.pluck(:id)).to eq [account.id]
      end
    end

    context 'with a partner' do
      let(:partner) { create(:user) }
      let!(:relationship) { Relationship.create_couple(user: user, partner: partner) }
      let!(:partner_account) { create(:account, user: partner) }

      it 'returns all accounts the user has access to' do
        expect(subject.accounts.pluck(:id)).to match_array [account.id, partner_account.id]
      end
    end
  end
end