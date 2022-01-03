require 'rails_helper'

RSpec.describe Fraud::CounterpartySync do
  include ActiveJob::TestHelper
  let!(:cp) { create :counterparty, :plaid }
  subject { described_class.new(counterparty: cp) }

  describe '.enqueue_pending' do
    it 'enqueues unsynced plaid counterparties' do
      expect { described_class.enqueue_pending }.to have_enqueued_job(
          Fraud::CounterpartySyncJob
        )
        .with(id: cp.id)
        .once
    end
  end

  describe '#process', :include_vault_client do
    context 'without external keys' do
      before { cp.external_keys.destroy_all }

      it 'sets sardine status to expected value' do
        expect { subject.process }.to change { cp.reload.sardine_status }.to(
          'ach_data_required'
        )
      end
    end

    context 'ACH data unavailable' do
      before do
        allow(vault_client.counterparty_api).to(
          receive(:get).and_return not_found_response
        )
      end

      it 'sets sardine status to expected value' do
        expect { subject.process }.to change { cp.reload.sardine_status }.to(
          'ach_data_not_available'
        )
      end
    end

    context 'ACH data available', :mock_sardine, :mock_plaid do
      let!(:ext_txes) do
        create_list(:external_transaction, 2, source: cp).map do |tx|
          {
            'account_id': tx.account_id,
            'amount': (tx.amount_in_cents.to_f / 100),
            'iso_currency_code': tx.iso_currency_code,
            'category': tx.categories,
            'category_id': tx.category_id,
            'date': tx.date,
            'location': tx.location,
            'name': tx.name,
            'merchant_name': tx.merchant_name,
            'payment_meta': tx.payment_meta,
            'payment_channel': tx.payment_channel,
            'pending': tx.pending,
            'pending_transaction_id': tx.pending_transaction_id,
            'transaction_id': tx.transaction_id,
            'transaction_type': tx.transaction_type
          }
        end
      end

      it 'syncs plaid data to Sardine' do
        expect(vault_client.sardine_bank_api).to receive(
          :submit_plaid_transaction_data
        ).with(
          params: {
            session_key: cp.creator.universal_id,
            id: cp.plaid_account_id,
            balance: cp.last_current_balance,
            account_number: '123456789',
            routing_number: '987654321',
            account_type: 'checking',
            balanceCurrencyCode: 'USD',
            transactions: nil,
            auth: nil,
            identity: nil,
            balances: mocked_plaid_balance_response
          }
        )
        subject.process
      end

      it 'sets sardine status & sync timestamp to expected value' do
        expect { subject.process }.to change {
          cp.reload.slice(
            :sardine_status,
            :sardine_synced_at,
            :sardine_initially_synced_at
          )
        }.to(
          'sardine_initially_synced_at' => a_kind_of(Time),
          'sardine_synced_at' => a_kind_of(Time),
          'sardine_status' => 'complete'
        )
      end

      context 'initial sync' do
        subject { described_class.new(counterparty: cp, full_sync: true) }

        it 'syncs plaid data to Sardine' do
          expect(vault_client.sardine_bank_api).to receive(
            :submit_plaid_transaction_data
          ).with(
            params: {
              session_key: cp.creator.universal_id,
              id: cp.plaid_account_id,
              balance: cp.last_current_balance,
              account_number: '123456789',
              routing_number: '987654321',
              account_type: 'checking',
              balanceCurrencyCode: 'USD',
              transactions: a_collection_containing_exactly(*ext_txes),
              auth: mocked_plaid_auth_response,
              identity: {
                accounts: mocked_plaid_identity_response
              },
              balances: mocked_plaid_balance_response
            }
          )
          subject.process
        end
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
