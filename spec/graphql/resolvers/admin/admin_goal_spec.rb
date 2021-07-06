require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Goal do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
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
      target_amount_in_cents: 123
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            id: goal.id
          )
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns the goal associated with the id' do
        expect(subject.resolve(id: goal.id)).to eq goal
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentAdmin' }
    let(:query_string) do
      <<-GRAPHQL
          query adminGoal($id: ID!) {
            adminGoal(id: $id) {
              id
              goalType
              nickname
              targetAmountInCents
              ledgerItems {
                id
              }
            }
          }
        GRAPHQL
    end

    context 'goal type' do
      let(:response) do
        query(query_string, variables: { id: goal.id }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data['adminGoal']).to eq(
          {
            'id' => goal.id.to_s,
            'goalType' => goal.purpose,
            'nickname' => goal.nickname,
            'targetAmountInCents' => goal.target_amount_in_cents,
            'ledgerItems' => goal.ledger_items
          }
        )
      end
    end
  end
end
