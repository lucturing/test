require 'rails_helper'

RSpec.describe Vault::Interfaces::Sardine::Bank do
  let(:fake_client) { instance_double('Vault::Adapters::SardineApi') }
  subject { described_class.new(client: fake_client) }

  describe '#submit_plaid_transaction_data' do
    context 'with the minimum amount of data' do
      let(:params) do
        {
          user_id: 1,
          session_key: 'sesshun kee',
          account_number: 'account_number',
          routing_number: 'routing_number',
          account_type: 'account_type',
          balance_currency_code: 'balance_currency_code',
          balance: 'balance',
          id: 'id'
        }
      end

      it 'makes the expected request' do
        expect(fake_client).to receive(:post).with(
          resource: '/v1/banks/transactions',
          data: {
            customerId: 1,
            sessionKey: 'sesshun kee',
            bank: {
              accountNumber: 'account_number',
              routingNumber: 'routing_number',
              accountType: 'account_type',
              balanceCurrencyCode: 'balance_currency_code',
              balance: 'balance',
              id: 'id',
              idSource: 'plaid'
            },
            plaidData: {},
            transactionSource: 'plaid'
          }
        )
        subject.submit_plaid_transaction_data(params: params)
      end
    end

    context 'with MAXIMUM DATA' do
      let(:params) do
        {
          user_id: 1,
          session_key: 'sesshun kee',
          account_number: 'account_number',
          routing_number: 'routing_number',
          account_type: 'account_type',
          balance_currency_code: 'balance_currency_code',
          balance: 'balance',
          id: 'id',
          transactions: [{ a: :b }],
          auth: [{ c: :d }],
          balances: [{ e: :f }],
          identity: [{ g: :h }]
        }
      end

      it 'makes the expected request' do
        expect(fake_client).to receive(:post).with(
          resource: '/v1/banks/transactions',
          data: {
            customerId: 1,
            sessionKey: 'sesshun kee',
            bank: {
              accountNumber: 'account_number',
              routingNumber: 'routing_number',
              accountType: 'account_type',
              balanceCurrencyCode: 'balance_currency_code',
              balance: 'balance',
              id: 'id',
              idSource: 'plaid'
            },
            plaidData: {
              authResponse: '[{"c":"d"}]',
              balanceResponse: '[{"e":"f"}]',
              identityResponse: '[{"g":"h"}]',
              transactionsResponse: '[{"a":"b"}]'
            },
            transactionSource: 'plaid'
          }
        )
        subject.submit_plaid_transaction_data(params: params)
      end
    end
  end
end
