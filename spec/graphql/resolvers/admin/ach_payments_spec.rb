require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::AchPayments do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:xfer) do
    create(
      :transfer,
      from: account,
      to: cp,
      creator: user,
      amount_in_cents: 10_000,
      context: 'paysomeone'
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class.new(object: nil, context: {}, field: nil).resolve(
            account_id: account.id
          )
        expect(r.transfers).to eq nil
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated admin' do
      it 'raises an error with no args' do
        expect { subject.resolve }.to raise_error ArgumentError
      end

      it 'raises an error if account cannot be found' do
        expect { subject.resolve(account_id: 1234) }.to raise_exception(
          ActiveRecord::RecordNotFound
        )
      end

      it 'returns the payments for the account with valid arguments' do
        r = subject.resolve(account_id: account.id)
        expect(r.transfers.to_a).to eq [xfer]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
      query adminAchPayments($accountId: ID!) {
        adminAchPayments(accountId: $accountId) {
          transfers {
            id
            amountInCents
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
          }
        }
      }
      GRAPHQL
    end

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: { account_id: account.id }, context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminAchPayments']['transfers']).to eq(
          [
            {
              'id' => xfer.id.to_s,
              'from' => { 'id' => xfer.from.id.to_s },
              'to' => { 'id' => xfer.to.id.to_s },
              'amountInCents' => xfer.amount_in_cents
            }
          ]
        )
      end
    end
  end
end
