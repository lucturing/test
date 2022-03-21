require 'rails_helper'

describe Mutations::Admin::EditBankLock, :include_vault_client do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:allow_lock_api) do
    allow(vault_client.account_api).to receive(:request_lock).and_return(
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { account: account, errors: [] }.to_json
        )
      )
    )
  end

  let(:allow_unlock_api) do
    allow(vault_client.account_api).to receive(:request_unlock).and_return(
      Vault::Responses::TreasuryPrime.new(
        OpenStruct.new(
          status: 200,
          body: { account: account, errors: [] }.to_json
        )
      )
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(account_id: account.id, status: 'lock')
        ).to eq OpenStruct.new(
             account: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      context 'locking' do
        before { allow_lock_api }

        it 'sends a lock request to the bank provider' do
          expect(vault_client.account_api).to receive(:request_lock)
            .with(
              { id: account.tp_id, reason: Account::BANK_LOCK_REASONS.last }
            )
            .and_return(
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  status: 200,
                  body: { account: account, errors: [] }.to_json
                )
              )
            )
          expect(
            subject.resolve(
              account_id: account.id,
              status: 'lock',
              reason: Account::BANK_LOCK_REASONS.last
            )
          ).to eq OpenStruct.new(account: account.reload, errors: [])
        end

        it 'returns an error if attempting to lock without a non accepted reason' do
          expect(vault_client).to_not receive(:account_api)
          expect(
            subject.resolve(
              account_id: account.id,
              status: 'lock',
              reason: 'spgaghetti'
            )
          ).to eq OpenStruct.new(
               account: nil,
               errors: [
                 {
                   path: %w[attributes reason],
                   message: 'is not an acceptable reason'
                 }
               ]
             )
        end

        it 'returns an error if attempting to lock without a reason' do
          expect(vault_client).to_not receive(:account_api)
          expect(
            subject.resolve(account_id: account.id, status: 'lock')
          ).to eq OpenStruct.new(
               account: nil,
               errors: [
                 {
                   path: %w[attributes reason],
                   message: 'is not an acceptable reason'
                 }
               ]
             )
        end

        it 'returns an error if attempting to lock an already locked account' do
          account.update(tp_locked: true)
          expect(vault_client).to_not receive(:account_api)
          expect(
            subject.resolve(
              account_id: account.id,
              status: 'lock',
              reason: Account::BANK_LOCK_REASONS.last
            )
          ).to eq OpenStruct.new(
               account: nil,
               errors: [
                 { path: %w[attributes account], message: 'is already locked' }
               ]
             )
        end
      end

      context 'unlocking' do
        before { allow_unlock_api }

        it 'sends a request to unlock the account' do
          account.update(tp_locked: true)
          expect(vault_client.account_api).to receive(:request_unlock)
            .with(id: account.tp_id)
            .and_return(
              Vault::Responses::TreasuryPrime.new(
                OpenStruct.new(
                  status: 200,
                  body: { account: account, errors: [] }.to_json
                )
              )
            )
          expect(
            subject.resolve(account_id: account.id, status: 'unlock')
          ).to eq OpenStruct.new(account: account.reload, errors: [])
        end

        it 'returns an error when attempting to unlock an already unlocked account' do
          expect(vault_client.account_api).to_not receive(:request_unlock)
          expect(
            subject.resolve(account_id: account.id, status: 'unlock')
          ).to eq OpenStruct.new(
               account: nil,
               errors: [
                 {
                   path: %w[attributes account],
                   message: 'is already unlocked'
                 }
               ]
             )
        end
      end
    end
  end
end
