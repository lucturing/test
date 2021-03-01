require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Goals do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:goal) do
    create(
      :goal,
      user_ids: [user.id, partner.id],
      creator: user,
      goal_type: 'savings',
      nickname: 'my goal',
      target_amount_in_cents: 123
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        r =
          described_class.new(object: nil, context: {}, field: nil).resolve(
            account_id: account.id
          )
        expect(r.goals).to eq Goal.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated user' do
      it 'returns goals an account has' do
        r = subject.resolve(account_id: account.id)
        expect(r.goals.to_a).to eq [goal]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) do
      <<-GRAPHQL
          query adminGoals($accountId: ID!) {
            adminGoals(accountId: $accountId) {
              id
              pageCount
              goals {
                goalType
                nickname
                targetAmountInCents
              }
            }
          }
        GRAPHQL
    end

    context 'goal type' do
      let(:response) do
        query(
          query_string,
          variables: { account_id: account.id }, context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminGoals']['goals']).to eq(
          [
            {
              'goalType' => goal.goal_type,
              'nickname' => goal.nickname,
              'targetAmountInCents' => goal.target_amount_in_cents
            }
          ]
        )
      end
    end
  end
end
