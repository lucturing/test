require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Payments do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:ach) do
    create(
      :transfer,
      from: account,
      to: cp,
      creator: user,
      amount_in_cents: 10_000,
      context: 'paysomeone',
      provider: 'ach'
    )
  end

  let!(:wire) do
    create(
      :transfer,
      from: account,
      to: cp,
      creator: user,
      amount_in_cents: 15_000,
      context: 'paysomeone',
      provider: 'wire'
    )
  end

  let!(:check) do
    create(
      :transfer,
      from: account,
      to: cp,
      creator: user,
      amount_in_cents: 20_000,
      context: 'paysomeone',
      provider: 'check_issue'
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id, provider: 'ach')
        expect(r.transfers).to eq ::Transfer.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated admin' do
      it 'raises an error with no args' do
        expect { subject.resolve }.to raise_error ArgumentError
      end

      it 'returns the payments for the account with a provider of ach' do
        r = subject.resolve(account_id: account.id, provider: 'ach')
        expect(r.transfers.to_a).to eq [ach]
        expect(r.page_count).to eq 1
      end

      it 'returns the payments for the account with a provider of wire' do
        r = subject.resolve(account_id: account.id, provider: 'wire')
        expect(r.transfers.to_a).to eq [wire]
        expect(r.page_count).to eq 1
      end

      it 'returns the payments for the account with a provider of check' do
        r = subject.resolve(account_id: account.id, provider: 'wire')
        expect(r.transfers.to_a).to eq [wire]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminPayments($accountId: ID!, $provider: PaymentProviderType!) {
        adminPayments(accountId: $accountId, provider: $provider) {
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

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id,
            provider: 'ach'
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminPayments']['transfers']).to eq(
          [
            {
              'id' => ach.id.to_s,
              'from' => {
                'id' => ach.from.id.to_s
              },
              'to' => {
                'id' => ach.to.id.to_s
              },
              'amountInCents' => ach.amount_in_cents
            }
          ]
        )
      end
    end
  end
end
