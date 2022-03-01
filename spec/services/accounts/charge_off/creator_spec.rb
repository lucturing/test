require 'rails_helper'
include GraphQL::TestHelpers

RSpec.describe Accounts::ChargeOff::Creator do
  let!(:account) { create(:account, last_current_balance: 100_000) }
  let!(:fees_account) { create :internal_account, key: 'funding-book-mirror' }

  let(:code) { 'account_close_charge_off' }

  let(:subject) { described_class.new(account: account) }

  let(:allow_book_api) do
    allow(vault_client.book_api).to receive(:create).and_return(
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    )
  end

  describe '#create_charge_off', :include_vault_client do
    before { allow_book_api }

    it 'returns the ia code' do
      expect(described_class::CODE).to eq code
    end

    context 'with a balance above 0' do
      it 'creates an internal adjustment' do
        expect(InternalAdjustment).to receive(:new).with(
          {
            source: account,
            from: fees_account,
            to: account,
            amount_in_cents: account.last_current_balance,
            creator: Admin.system_account,
            code: code,
            idempotency_key: "#{code}-#{account.class}-#{Date.current}"
          }
        )
        subject.create_charge_off
      end
    end

    context 'with a balance of 0 or below' do
      it 'raises an error if the last current balance of the account is 0' do
        account.update(last_current_balance: 0)
        expect(InternalAdjustment).to_not receive(:new)
        expect(subject.create_charge_off).to eq [
             { field: 'balance', error: 'must be above 0 to charge off' }
           ]
      end

      it 'raises an error if the balance is negative' do
        account.update(last_current_balance: -10_000)
        expect(InternalAdjustment).to_not receive(:new)
        expect(subject.create_charge_off).to eq [
             { field: 'balance', error: 'must be above 0 to charge off' }
           ]
      end
    end

    it 'returns nil if no account is found' do
      expect(described_class.new(account: {}).create_charge_off).to eq nil
    end

    it 'returns an error if the recipients bank client is different from the internal account' do
      account.update(bank_client: 'simon_enterprises')
      expect(subject.create_charge_off).to eq [
           {
             field: 'internal_account',
             error: 'does not match account bank client'
           }
         ]
    end
  end
end
