require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::FundingOptions do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let!(:counterparty) { create(:counterparty, creator: user) }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve).to eq OpenStruct.new(
           accounts: [],
           counterparties: [],
           goals: [],
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with an authenticated user' do
    context 'without including deleted counterparties' do
      it 'returns counterparties for the current user' do
        expect(subject.resolve).to eq OpenStruct.new(
             accounts: [account],
             counterparties: [counterparty],
             goals: [goal],
             errors: []
           )
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query fundingOptions {
          fundingOptions {
            accounts {
              id
            }
            counterparties {
              id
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
    end

    context 'conversation type' do
      let(:response) { query(query_string, variables: {}, context: ctx) }

      it 'should return the expected response' do
        r = response.data['fundingOptions']
        expect(r['accounts'][0]['id']).to eq account.id.to_s
        expect(r['counterparties'][0]['id']).to eq counterparty.id.to_s
        expect(r['goals'][0]['id']).to eq goal.id.to_s
      end
    end
  end
end
