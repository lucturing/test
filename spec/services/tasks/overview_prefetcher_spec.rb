require 'rails_helper'

RSpec.describe Tasks::OverviewPrefetcher do
  let(:user) { create(:user) }
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      plaid_access_token: '1234',
      linked: true
    )
  end
  let(:subject) { described_class.new(user: user) }

  describe '#new' do
    it 'requires a user' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'triggers each counterparty to update balances' do
      expect(Counterparties::PlaidBalanceUpdaterJob).to receive(:perform_later)
        .with(id: counterparty.id)
      expect(user).to receive_message_chain(
        :counterparties,
        :active,
        :visible
      ).and_return [counterparty]
      subject.process
    end
  end
end
