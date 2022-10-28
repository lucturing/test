require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateGoals do
  let!(:user) { create(:user, :with_account) }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      goals: [
        {
          nickname: 'My goal',
          emoji: '🍀',
          purpose: 'custom',
          target_amount_in_cents: 120_000,
          target_date: 1.year.from_now.to_date,
          autosave: true,
          auto_amount_in_cents: 10_000,
          auto_frequency: 'monthly',
          auto_start_date: 1.week.from_now.to_date,
          auto_day_one: 1,
          auto_from_id: counterparty.id,
          auto_from_type: counterparty.class.to_s,
          account_id: user.main_account.id
        }
      ]
    }
  end

  before do
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             goals: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected goals when theyre valid and created' do
        resp = subject.resolve(**args)
        expect(resp.goals).to_not be_empty
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if theyre present' do
        data = args[:goals][0]
        data[:nickname] = nil
        resp = subject.resolve(goals: [data])
        expect(resp.goals).to eq []
        expect(resp.errors).to eq [
             { path: %w[attributes nickname], message: "can't be blank" }
           ]
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createGoals($input: CreateGoalsInput!) {
        createGoals(input: $input) {
          goals {
            id
            nickname
            emoji
            goalType
            targetAmountInCents
          }
        }
      }
      GRAPHQL
    let(:goal_data) do
      {
        nickname: 'General',
        emoji: '🍄',
        goal_type: 'general',
        target_amount_in_cents: 10_000
      }
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            goals: [goal_data]
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      goals = response.data.dig('createGoals', 'goals')
      goal = goals.first
      expect(goal).to be_present
      expect(goal['id']).to_not eq nil
      expect(goal['emoji']).to eq '🍄'
      expect(goal['nickname']).to eq 'General'
      expect(goal['goalType']).to eq 'general'
      expect(goal['targetAmountInCents']).to eq 10_000
    end
  end
end
