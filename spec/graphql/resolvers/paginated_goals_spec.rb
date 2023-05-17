require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedGoals do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:goal) { create(:goal, emoji: '🌺', account: account, creator: user) }
  let!(:goal2) { create(:goal, emoji: '🌺', account: account, creator: user) }
  let!(:goa3) { create(:goal, emoji: '🌺', account: account, creator: user) }

  let!(:soft_archived_goal) do
    create(
      :goal,
      soft_archived_at: 1.hours.ago,
      emoji: '🥐',
      account: account,
      creator: user
    )
  end

  let!(:archived_goal) do
    create(
      :goal,
      archived_at: 1.hours.ago,
      emoji: '🤷‍♀️',
      account: account,
      creator: user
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
        ).to eq Goal.none
      end
    end

    context 'with an authenticated user' do
      it 'returns the ordered page count of goals a user has' do
        expect(
          subject.resolve(filter: 'all', per_page: 2, account_ids: [account.id])
        ).to(match_array [goal, goal2])
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query paginatedGoals($perPage: Int, $accountIds: [ID!]) {
          paginatedGoals(perPage: $perPage, accountIds: $accountIds) {
            id
            position
          }
        }
      GRAPHQL

    context 'goal type' do
      let(:response) do
        query(query_string, variables: { per_page: 1 }, context: context)
      end
      let!(:convo) { create :conversation, source: goal }
      let!(:comment) { create :comment, conversation: convo, body: 'hi there' }

      it 'should return the expected response' do
        SubaccountUserPreference.update_all(position: 100)
        goal2.subaccount_user_preferences.update_all(position: 0)
        g = OpenStruct.new(response.data['paginatedGoals'][0])
        expect(g.id).to eq goal2.id.to_s
        expect(g.position).to eq 0
      end
    end
  end
end
