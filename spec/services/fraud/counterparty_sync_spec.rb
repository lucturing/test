require 'rails_helper'

RSpec.describe Fraud::CounterpartySync do
  include ActiveJob::TestHelper
  let(:user) { create :user }
  let!(:cp) { create :counterparty, :plaid, creator: user }
  let(:subject) { described_class.new(counterparty: cp) }

  # disabled 1/5/2023
  # describe '.enqueue_pending' do
  #   it 'enqueues unsynced plaid counterparties' do
  #     expect { described_class.enqueue_pending }.to have_enqueued_job(
  #         Fraud::CounterpartySyncJob
  #       )
  #       .with(id: cp.id)
  #       .once
  #   end
  # end

  # describe '#process', :include_vault_client do
  #   context 'without external keys' do
  #     before { cp.external_keys.destroy_all }

  #     it 'sets sardine status to expected value' do
  #       expect { subject.process }.to change { cp.reload.sardine_status }.to(
  #         'ach_data_required'
  #       )
  #     end
  #   end

  #   context 'ACH data unavailable' do
  #     before do
  #       allow(vault_client.counterparty_api).to(
  #         receive(:get).and_return not_found_response
  #       )
  #     end

  #     it 'sets sardine status to expected value' do
  #       expect { subject.process }.to change { cp.reload.sardine_status }.to(
  #         'ach_data_not_available'
  #       )
  #     end
  #   end

  #   context 'ACH data available', :mock_sardine, :mock_plaid do
  #     it 'syncs plaid data to Sardine' do
  #       expect(vault_client.sardine_bank_api).to receive(
  #         :submit_plaid_transaction_data
  #       ).with(
  #         params: {
  #           user_id: user.id.to_s,
  #           session_key: cp.creator.universal_id,
  #           id: cp.plaid_account_id,
  #           balance: cp.last_current_balance,
  #           account_number: '123456789',
  #           routing_number: '987654321',
  #           account_type: 'checking',
  #           balanceCurrencyCode: 'USD',
  #           # transactions: mocked_plaid_transactions_response.to_h,
  #           transactions: {},
  #           auth: nil,
  #           identity: nil,
  #           balances: mocked_plaid_balance_response
  #         }
  #       )
  #       subject.process
  #     end

  #     it 'sets sardine status & sync timestamp to expected value' do
  #       expect { subject.process }.to change {
  #         cp.reload.slice(
  #           :sardine_status,
  #           :sardine_synced_at,
  #           :sardine_initially_synced_at
  #         )
  #       }.to(
  #         'sardine_initially_synced_at' => a_kind_of(Time),
  #         'sardine_synced_at' => a_kind_of(Time),
  #         'sardine_status' => 'complete'
  #       )
  #     end

  #     context 'api weirdness/failure' do
  #       let(:expected_sardine_bank_tx_response) do
  #         Vault::Responses::Sardine.new(
  #           OpenStruct.new(
  #             status: 200,
  #             # Example taken from https://docs.sardine.ai/api/reference/operation/v1-bank/
  #             body: 'null'
  #           )
  #         )
  #       end

  #       it 'sets sardine status & sync timestamp to expected value' do
  #         expect { subject.process }.to change {
  #           cp.reload.slice(
  #             :sardine_status,
  #             :sardine_synced_at,
  #             :sardine_initially_synced_at
  #           )
  #         }.to(
  #           'sardine_initially_synced_at' => nil,
  #           'sardine_synced_at' => nil,
  #           'sardine_status' => 'failed'
  #         )
  #       end

  #       it 'creates an error log' do
  #         expect { subject.process }.to change { ErrorLog.count }

  #         expect(ErrorLog.last).to have_attributes(
  #           location: "#{described_class}#process",
  #           message: 'Received error from Sardine bank/transactions API',
  #           source: cp,
  #           data: {
  #             'error' => {
  #               'data' => {
  #                 'table' => {}
  #               },
  #               'status' => 200
  #             }
  #           }
  #         )
  #       end
  #     end

  #     context 'initial sync' do
  #       let(:subject) { described_class.new(counterparty: cp, full_sync: true) }

  #       it 'syncs plaid data to Sardine' do
  #         expect(vault_client.sardine_bank_api).to receive(
  #           :submit_plaid_transaction_data
  #         ).with(
  #           params: {
  #             user_id: user.id.to_s,
  #             session_key: cp.creator.universal_id,
  #             id: cp.plaid_account_id,
  #             balance: cp.last_current_balance,
  #             account_number: '123456789',
  #             routing_number: '987654321',
  #             account_type: 'checking',
  #             balanceCurrencyCode: 'USD',
  #             # transactions: mocked_plaid_transactions_response,
  #             transactions: {},
  #             auth: mocked_plaid_auth_response,
  #             identity: mocked_plaid_identity_response,
  #             balances: mocked_plaid_balance_response
  #           }
  #         )
  #         subject.process
  #       end
  #     end
  #   end
  # end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
