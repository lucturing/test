require 'rails_helper'
include GraphQL::TestHelpers

describe Subscriptions::FundingOptions do
  let!(:account) { create(:account) }
  let!(:other_account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let!(:counterparty) { create(:counterparty, creator: user) }
  let!(:other_counterparty) do
    create(:counterparty, creator: user, account: other_account)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '.subscribe' do
    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'proxies the response from the resolver' do
        resolver =
          Resolvers::FundingOptions.new(object: nil, field: nil, context: ctx)
        expect(resolver).to receive(:resolve)
          .with(account_id: account.id)
          .and_call_original
        expect(Resolvers::FundingOptions).to receive(:new).and_return resolver
        subject.resolve(account_id: account.id)
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.subscribe(account_id: account.id)).to eq OpenStruct.new(
             accounts: [],
             counterparties: [],
             astra_counterparties: [],
             goals: [],
             teams: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end
  end

  describe '.update' do
    let(:subscription_update) { true }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'proxies the response from the resolver' do
        resolver =
          Resolvers::FundingOptions.new(object: nil, field: nil, context: ctx)
        expect(resolver).to receive(:resolve)
          .with(account_id: account.id)
          .and_call_original
        expect(Resolvers::FundingOptions).to receive(:new).and_return resolver
        subject.resolve(account_id: account.id)
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty array' do
        expect(subject.update(account_id: account.id)).to eq OpenStruct.new(
             accounts: [],
             counterparties: [],
             astra_counterparties: [],
             goals: [],
             teams: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      subscription fundingOptions($accountId: ID!) {
        fundingOptions(accountId: $accountId) {
          accounts {
            id
          }
          counterparties {
            id
          }
          astraCounterparties {
            id
          }
          goals {
            id
          }
          errors {
            path
            message
          }
          teams {
            id
            name
            accounts {
              id
              counterparties {
                id
              }
              goals {
                id
              }
            }
          }
        }
      }
      GRAPHQL

    let(:ctx) do
      { current_user: user, channel: MockActionCable::MockChannel.new }
    end

    let(:response) do
      query(query_string, variables: { account_id: account.id }, context: ctx)
    end

    before { MockActionCable.clear_mocks }

    it 'should return the expected response' do
      expect(response.data).to eq (
           {
             'fundingOptions' => {
               'accounts' => [{ 'id' => account.id.to_s }],
               'counterparties' => [
                 { 'id' => counterparty.id.to_s },
                 { 'id' => other_counterparty.id.to_s }
               ],
               'astraCounterparties' => [],
               'teams' => [
                 {
                   'id' => account.team.id.to_s,
                   'name' => account.team.name,
                   'accounts' => [
                     {
                       'id' => account.id.to_s,
                       'counterparties' => [
                         { 'id' => counterparty.id.to_s },
                         { 'id' => other_counterparty.id.to_s }
                       ],
                       'goals' => [{ 'id' => goal.id.to_s }]
                     }
                   ]
                 }
               ],
               'errors' => [],
               'goals' => [{ 'id' => goal.id.to_s }]
             }
           }
         )
    end
  end
end
