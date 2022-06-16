require 'rails_helper'

RSpec.describe Fraud::CounterpartyBlacklistChecker, :include_vault_client do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }

  let!(:counterparty) { create(:counterparty, creator: user) }

  let(:subject) do
    described_class.new(
      account_number: counterparty.account_number,
      routing_number: counterparty.routing_number
    )
  end

  describe '#is_blacklisted?' do
    context 'is blacklisted' do
      before { counterparty.blacklist }
      it 'returns true if the counterparty is already blacklisted' do
        expect(subject.is_blacklisted?).to eq true
      end
    end

    context 'not blacklisted' do
      it 'returns false if the counterparty is not blacklisted' do
        expect(subject.is_blacklisted?).to eq false
      end
    end
  end
end
