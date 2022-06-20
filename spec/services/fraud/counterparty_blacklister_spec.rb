require 'rails_helper'

RSpec.describe Fraud::CounterpartyBlacklister, :include_vault_client do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }

  let(:subject) { described_class.new(account: account) }

  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Bank of Cheese')
  end

  describe '#process' do
    context 'an account with counterparties' do
      let(:deterministic_hasher) do
        Fraud::DeterministicHash.new(value: counterparty.account_number)
      end

      it 'black lists the counterparties that belong to any users on the account' do
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect(counterparty.blacklisted_at).to eq nil
          subject.process
          cp = counterparty.reload

          expect(cp).to have_attributes(
            blacklisted_at: Time.current.beginning_of_minute,
            cached_routing_number: counterparty.routing_number,
            encrypted_account_number: deterministic_hasher.hashed_value
          )
        end
      end

      it 'stores a hashed value, not the raw account number' do
        expect(counterparty.encrypted_account_number).to eq nil
        subject.process
        cp = counterparty.reload
        expect(cp.encrypted_account_number).to eq deterministic_hasher
             .hashed_value
      end

      it 'calls the DeterministicHash SO to hash the account number before saving' do
        expect(Fraud::DeterministicHash).to receive(:new).with(
          value: counterparty.account_number
        ).and_return deterministic_hasher
        subject.process
      end

      it 'safely exits if the counterparties are already blacklisted' do
        counterparty.update(blacklisted_at: 1.hours.ago)
        expect(counterparty).to_not receive(:update)
        subject.process
      end
    end
  end
end
