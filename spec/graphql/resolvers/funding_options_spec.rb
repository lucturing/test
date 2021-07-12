require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::FundingOptions do
  let!(:account) { create(:account) }
  let!(:other_account) { create(:account) }
  let!(:user) { account.users.first }
  let(:team_creator) do
    Teams::Creator.new(
      accounts: [account],
      members: account.users,
      name: 'Bojangles',
      creator: user
    )
  end
  let!(:team) do
    team_creator.create
    team_creator.result
  end

  let!(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let!(:other_goal) do
    create(
      :goal,
      account: other_account,
      creator: user,
      user_ids: other_account.user_ids
    )
  end
  let!(:counterparty) { create(:counterparty, creator: user, account: account) }
  let!(:other_counterparty) do
    create(:counterparty, creator: user, account: other_account)
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    Accounts::OwnerAssigner.new(account: other_account, user: user).process
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq OpenStruct.new(
           accounts: [],
           counterparties: [],
           goals: [],
           teams: [],
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with an authenticated user' do
    context 'when an account ID is specified' do
      it 'returns counterparties for the current user + this account' do
        result = subject.resolve(account_id: account.id)
        expect(result).to eq OpenStruct.new(
             accounts: [account, other_account],
             counterparties: [counterparty],
             goals: [goal],
             teams: [team],
             errors: []
           )
      end
    end

    context 'without including deleted counterparties' do
      it 'returns counterparties for the current user' do
        expect(subject.resolve).to eq OpenStruct.new(
             accounts: [account, other_account],
             counterparties: [counterparty, other_counterparty],
             goals: [goal, other_goal],
             teams: [team],
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query fundingOptions {
          fundingOptions {
            accounts {
              id
            }
            counterparties {
              id
              accountId
            }
            goals {
              id
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }

      it 'should return the expected response' do
        r = response.data['fundingOptions']
        expect(r['accounts'][0]['id']).to eq account.id.to_s
        expect(r['counterparties'][0]['id']).to eq counterparty.id.to_s
        expect(r['counterparties'][0]['accountId']).to eq account.id.to_s
        expect(r['goals'][0]['id']).to eq goal.id.to_s
      end
    end
  end
end
