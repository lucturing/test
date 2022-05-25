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
      account: account,
      creator: user,
      purpose: 'savings',
      nickname: 'my goal',
      target_amount_in_cents: 123,
      soft_archived_at: nil,
      archived_at: nil
    )
  end

  let!(:soft_archived_goal) do
    create(
      :goal,
      account: account,
      creator: user,
      purpose: 'savings',
      nickname: 'watermelon',
      target_amount_in_cents: 999_999,
      soft_archived_at: 1.hours.ago
    )
  end

  let!(:archived_goal) do
    create(
      :goal,
      account: account,
      creator: user,
      purpose: 'savings',
      nickname: 'my goal',
      target_amount_in_cents: 123,
      archived_at: 1.hours.ago
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        expect(r.goals).to eq Goal.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated user' do
      it 'returns all goals an account has' do
        r = subject.resolve(account_id: account.id)

        expect(r.goals.to_a).to eq [archived_goal, soft_archived_goal, goal]
        expect(r.page_count).to eq 1
      end

      context 'with filtering' do
        it 'returns goals that are soft archived' do
          response = subject.resolve(account_id: account.id, filter: 'soft')
          expect(response).to have_attributes(goals: [soft_archived_goal])
        end

        it 'returns goals that are archived' do
          expect(
            subject.resolve(account_id: account.id, filter: 'hard')
          ).to have_attributes(goals: [archived_goal])
        end

        it 'returns goals that are active' do
          expect(
            subject.resolve(account_id: account.id, filter: 'active')
          ).to have_attributes(goals: [goal])
        end
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) { <<-GRAPHQL }
          query adminGoals($accountId: ID!, $filter: GoalFilterType) {
            adminGoals(accountId: $accountId, filter: $filter ) {
              id
              pageCount
              goals {
                goalType
                nickname
                targetAmountInCents
                ledgerItems {
                  id
                }
              }
            }
          }
        GRAPHQL

    context 'goal type' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id,
            filter: 'active'
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminGoals']['goals']).to eq(
          [
            {
              'goalType' => goal.purpose,
              'nickname' => goal.nickname,
              'targetAmountInCents' => goal.target_amount_in_cents,
              'ledgerItems' => goal.ledger_items.to_a
            }
          ]
        )
      end
    end
  end
end
