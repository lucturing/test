require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transfers do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:bill) { create(:bill, frequency: 'monthly') }
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      source: bill.bill_payments.first,
      zeta_payee_id: account.users.last.id
    )
  end
  let!(:book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      it 'returns all returns transfers the user can see for include_all' do
        expect(
          subject.resolve(account_id: account.id, include_all: true)
        ).to contain_exactly(xfer, book_xfer)
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query transfers($includeAll: Boolean) {
          transfers(includeAll: $includeAll) {
            id
            creator {
              ... on User {
                id
              }
            }
            zetaPayee {
              name
              id
              avatar {
                url
              }
            }
            from {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
              ... on Counterparty {
                id
              }
            }
            to {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
              ... on Counterparty {
                id
              }
            }
            frequency
            zetaContext
            amountInCents
            eligibleForRetry
            billPayment {
              id
            }
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { include_all: true }, context: context)
    end

    it 'should return the expected response' do
      expect(response.data['transfers']).to(
        match_array(
          [
            {
              'zetaContext' => 'transfer',
              'id' => xfer.id.to_s,
              'creator' => {
                'id' => xfer.creator_id.to_s
              },
              'from' => {
                'id' => xfer.from.id.to_s
              },
              'to' => {
                'id' => xfer.to.id.to_s
              },
              'frequency' => 'monthly',
              'amountInCents' => xfer.amount_in_cents,
              'eligibleForRetry' => false,
              'billPayment' => {
                'id' => xfer.source_id.to_s
              },
              'zetaPayee' => {
                'name' => account.users.last.name,
                'id' => account.users.last.id.to_s,
                'avatar' => nil
              }
            },
            {
              'zetaContext' => 'transfer',
              'id' => book_xfer.id.to_s,
              'creator' => {
                'id' => xfer.creator_id.to_s
              },
              'from' => {
                'id' => book_xfer.from.id.to_s
              },
              'to' => {
                'id' => book_xfer.to.id.to_s
              },
              'frequency' => 'onetime',
              'amountInCents' => book_xfer.amount_in_cents,
              'eligibleForRetry' => false,
              'billPayment' => nil,
              'zetaPayee' => nil
            }
          ]
        )
      )
    end
  end
end
