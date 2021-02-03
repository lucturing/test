require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::TransfersForGoal do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_at: 1.day.from_now
    )
  end
  let!(:book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000,
      process_at: 1.day.from_now
    )
  end
  let!(:multi_disbursements_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_at: 1.day.from_now
    )
  end

  let!(:multi_disbursement) do
    multi_disbursements_xfer.disbursements.create(
      effects: [
        { to_id: goal.id, to_type: 'Goal', amount_in_cents: 5000 },
        { to_id: account.id, to_type: 'Account', amount_in_cents: 5000 }
      ]
    )
  end

  let!(:single_disbursement_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_at: 1.day.from_now
    )
  end

  let!(:single_disbursement) do
    single_disbursement_xfer.disbursements.create(
      effects: [{ to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_000 }]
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
          described_class.new(object: nil, context: {}, field: nil).resolve(
            goal_id: goal.id
          )
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      it 'returns all returns transfers the user can see for include_all',
         focus: true do
        expect(subject.resolve(goal_id: goal.id)).to match_array [
                      book_xfer,
                      single_disbursement_xfer
                    ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query transfersForGoal($goalId: ID!) {
          transfersForGoal(goalId: $goalId) {
            id
          }
        }
      GRAPHQL
    end

    let(:response) do
      query(query_string, variables: { goal_id: goal.id }, context: context)
    end

    it 'should return the expected response' do
      puts response.inspect
      expect(response.data['transfers'].map(&:id)).to match_array [
                    book_xfer.id.to_s,
                    single_disbursement_xfer.id.to_s
                  ]
    end
  end
end
