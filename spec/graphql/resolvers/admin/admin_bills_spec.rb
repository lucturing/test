require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Bills do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:bcp) do
    create(:bill_counterparty, creator: user, account: account, tp_id: nil)
  end
  let!(:bill) do
    create(
      :bill,
      bill_counterparty: bcp,
      day_one: 4,
      name: 'food',
      amount_in_cents: 100,
      frequency: 'monthly',
      account: account,
      creator: user,
      starts_on: Date.current
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        expect(r.bills).to eq Bill.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated user' do
      it 'returns bills an account has' do
        r = subject.resolve(account_id: account.id)
        expect(r.bills.to_a).to eq [bill]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) { <<-GRAPHQL }
            query adminBills($accountId: ID!) {
              adminBills(accountId: $accountId) {
                id
                pageCount
                bills {
                  amountInCents
                  frequency
                  dayOne
                  name
                }
              }
            }
          GRAPHQL

    context 'bill type' do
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
        expect(response.data['adminBills']['bills']).to eq(
          [
            {
              'amountInCents' => bill.amount_in_cents,
              'frequency' => bill.frequency,
              'dayOne' => bill.day_one,
              'name' => bill.name
            }
          ]
        )
      end
    end
  end
end
