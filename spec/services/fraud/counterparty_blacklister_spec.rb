require 'rails_helper'

RSpec.describe Fraud::CounterpartyBlacklister, :include_vault_client do
  let!(:account) { create(:account) }
  let!(:another_account) { create(:account) }
  let!(:user) { account.users.first }

  let(:subject) { described_class.new(account: account) }

  let!(:counterparty) do
    create(:counterparty, creator_id: user.id, name: 'Bank of Cheese')
  end

  describe '#process' do
    context 'an account with counterparties' do
      it 'black lists the counterparties that belong to any users on the account' do
        Timecop.freeze do
          expect(counterparty.blacklisted_at).to eq nil
          subject.process
          expect(counterparty.reload.blacklisted_at).to eq Time.current
        end
      end

      it 'safely exits if the counterparties are already blacklisted' do
        counterparty.update(blacklisted_at: 1.hours.ago)
        expect(counterparty).to_not receive(:update)
        subject.process
      end
    end

    it 'saves hashed values for the counterparty account number' do
      subject.process
      cp = counterparty.reload
      expect(cp.encrypted_account_number).to_not eq cp.account_number
      expect(BCrypt::Password.new(cp.reload.encrypted_account_number)).to eq cp
           .account_number
    end
  end
end
