require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::TransfersForGoal do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:recurring_xfer) do
    xfer =
      create(
        :recurring_transfer,
        creator: user,
        from: cp,
        to: goal,
        starts_at: 1.month.ago,
        day_one: 1,
        frequency: 'monthly'
      )
    xfer.transfers.destroy_all
    xfer
  end
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_on: 1.day.from_now,
      recurring_transfer_id: recurring_xfer.id
    )
  end
  let!(:book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000,
      process_on: 1.day.from_now,
      recurring_transfer_id: recurring_xfer.id
    )
  end
  let!(:multi_disbursements_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: 1.day.from_now,
        recurring_transfer_id: recurring_xfer.id
      )
    xfer.disbursements.create(
      effects: [
        { to_id: goal.id, to_type: 'Subaccount', amount_in_cents: 5000 },
        { to_id: account.id, to_type: 'Account', amount_in_cents: 5000 }
      ],
      creator: user
    )
    xfer
  end

  let!(:single_disbursement_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        process_on: 1.day.from_now,
        recurring_transfer_id: recurring_xfer.id
      )
    xfer.disbursements.create(
      effects: [
        { to_id: goal.id, to_type: 'Subaccount', amount_in_cents: 10_000 }
      ],
      creator: user
    )
    xfer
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
      it 'returns all returns transfers the user can see for include_all' do
        response = subject.resolve(goal_id: goal.id)
        expect(response).to match_array [
                      book_xfer,
                      single_disbursement_xfer,
                      multi_disbursements_xfer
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
      expect(response.data['transfersForGoal']).to match_array [
                    { 'id' => book_xfer.id.to_s },
                    { 'id' => single_disbursement_xfer.id.to_s },
                    { 'id' => multi_disbursements_xfer.id.to_s }
                  ]
    end
  end
end
