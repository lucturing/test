require 'rails_helper'
include GraphQL::TestHelpers

RSpec.describe Accounts::ChargeOff::Creator do
  let!(:account) do
    create(
      :account,
      last_current_balance: -100_000,
      last_available_balance: -99_000
    )
  end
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
    before do
      allow_book_api
      allow(account).to receive(:raw_balance_data).with(
        force_refresh: true
      ).and_return true
    end

    it 'returns the ia code' do
      expect(InternalAdjustment::CHARGE_OFF_CODE).to eq code
    end

    context 'with a balance below 0' do
      it 'creates an internal adjustment' do
        expect(InternalAdjustment).to receive(:create)
          .with(
            {
              source: account,
              from: fees_account,
              to: account,
              amount_in_cents: account.last_current_balance.abs,
              creator: Admin.system_account,
              code: code,
              idempotency_key: "#{code}-#{account.id}-#{Date.current}"
            }
          )
          .and_call_original
        subject.create_charge_off
      end
    end

    context 'with a balance above 0' do
      it 'raises an error if the last current balance of the account is above 0' do
        account.update(last_current_balance: 12_328)
        expect(InternalAdjustment).to_not receive(:new)
        expect(subject.create_charge_off).to eq [
             { field: 'balance', error: 'must be below 0 to charge off' }
           ]
      end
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
