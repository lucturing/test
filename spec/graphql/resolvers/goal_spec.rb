require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Goal do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:goal) do
    create(:goal, account: account, users: [user, partner], creator: user)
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
            id: goal.id
          )
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns accounts a user has' do
        expect(subject.resolve(id: goal.id)).to eq goal
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) do
      <<-GRAPHQL
        query goal($id: ID!) {
          goal(id: $id) {
            id
            archivedAt
            archiver {
              id
            }
            goalType
            nickname
            targetAmountInCents
            targetDate
            creator {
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
        t = Time.now.utc
        goal.update(
          archived_at: t,
          archiver: user,
          goal_type: 'savings',
          nickname: 'my goal',
          target_amount_in_cents: 123,
          target_date: t,
          creator: user
        )
        g = OpenStruct.new(response.data['goal'])
        expect(g.id).to eq goal.id.to_s
        expect(g.archivedAt.to_time.to_i).to eq t.to_i
        expect(g.archiver['id']).to eq user.id.to_s
        expect(g.goalType).to eq 'savings'
        expect(g.nickname).to eq 'my goal'
        expect(g.targetAmountInCents).to eq 123
        expect(g.targetDate.to_date).to eq t.to_date
        expect(g.creator['id']).to eq user.id.to_s
      end
    end
  end
end
