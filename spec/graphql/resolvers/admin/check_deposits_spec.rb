require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CheckDeposits do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let!(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      account: account
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        expect(r.check_deposits).to eq CheckDeposit.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated admin' do
      it 'returns the check deposits for the user' do
        r = subject.resolve(account_id: account.id)
        expect(r.check_deposits.to_a).to eq [check_deposit]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminCheckDeposits($accountId: ID!) {
          adminCheckDeposits(accountId: $accountId) {
            id
            pageCount
            checkDeposits {
              id
              amountInCents
              memo
            }
          }
        }
      GRAPHQL

    context 'check deposits type' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCheckDeposits']['checkDeposits']).to eq(
          [
            {
              'id' => check_deposit.id.to_s,
              'amountInCents' => check_deposit.amount_in_cents,
              'memo' => check_deposit.memo
            }
          ]
        )
      end
    end
  end
end
