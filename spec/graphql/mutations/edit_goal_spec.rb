require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditGoal do
  let!(:user) { create(:user, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, account: user.main_account, creator: user) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(id: goal.id, nickname: 'hello')).to eq OpenStruct
           .new(
           goal: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  describe '#resolve' do
    context 'with a logged in user' do
      describe 'updating nickname' do
        it 'updates the nickname if provided' do
          resp = subject.resolve(id: goal.id, nickname: 'hello')
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.nickname).to eq 'hello'
        end

        it 'doesnt clear the nickname if empty is sent' do
          name = goal.nickname
          resp = subject.resolve(id: goal.id, nickname: '')
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.nickname).to eq name
        end

        it 'doesnt clear the nickname if nil is sent' do
          name = goal.nickname
          resp = subject.resolve(id: goal.id, nickname: nil)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.nickname).to eq name
        end
      end

      describe 'changing goal type' do
        it 'updates the goal_type if provided' do
          resp = subject.resolve(id: goal.id, goal_type: 'wedding')
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.goal_type).to eq 'wedding'
        end

        it 'doesnt clear the goal_type if empty is sent' do
          name = goal.goal_type
          resp = subject.resolve(id: goal.id, goal_type: '')
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.goal_type).to eq name
        end

        it 'doesnt clear the goal_type if nil is sent' do
          name = goal.goal_type
          resp = subject.resolve(id: goal.id, goal_type: nil)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.goal_type).to eq name
        end
      end

      describe 'changing target_amount_in_cents' do
        it 'updates the amount when provided' do
          expect(goal.target_amount_in_cents).to_not eq 123
          resp = subject.resolve(id: goal.id, target_amount_in_cents: 123)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.target_amount_in_cents).to eq 123
        end

        it 'updates the amount when nil is provided' do
          orig = goal.target_amount_in_cents
          expect(goal.target_amount_in_cents).to_not eq nil
          resp = subject.resolve(id: goal.id, target_amount_in_cents: nil)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.target_amount_in_cents).to eq orig
        end
      end

      context 'marking goal as completed' do
        it 'marks the goal as completed if true' do
          expect(goal.completed?).to eq false
          subject.resolve(id: goal.id, completed: true)
          expect(goal.reload.completed?).to eq true
        end

        it 'unmarks a goal as completed if false' do
          goal.mark_complete
          expect(goal.completed?).to eq true
          subject.resolve(id: goal.id, completed: false)
          expect(goal.reload.completed?).to eq false
        end

        it 'doesnt change the completed status if nil' do
          expect_any_instance_of(Goal).to_not receive(:mark_complete)
          subject.resolve(id: goal.id, completed: nil)
          goal.update(completed_at: Time.now.utc)
          expect_any_instance_of(Goal).to_not receive(:mark_incomplete)
          subject.resolve(id: goal.id, completed: nil)
        end
        it 'doesnt change the completed status if not passed' do
          expect_any_instance_of(Goal).to_not receive(:mark_complete)
          subject.resolve(id: goal.id)
          goal.update(completed_at: Time.now.utc)
          expect_any_instance_of(Goal).to_not receive(:mark_incomplete)
          subject.resolve(id: goal.id)
        end
        it 'doesnt change the autosave after completed status if not passed' do
          expect(goal.autosave_after_completed).to eq false
          subject.resolve(id: goal.id)
          expect(goal.reload.autosave_after_completed).to eq false
        end
      end

      describe 'autosave_after_completed' do
        it 'toggles autosave_after_completed' do
          expect(goal.autosave_after_completed).to eq false
          subject.resolve(id: goal.id, autosave_after_completed: true)
          expect(goal.reload.autosave_after_completed).to eq true
          subject.resolve(id: goal.id, autosave_after_completed: false)
          expect(goal.reload.autosave_after_completed).to eq false
        end
      end
    end
  end

  describe 'integration' do
    let(:account) { user.accounts.first }
    let!(:goal) do
      create(
        :goal,
        account: account,
        creator: user,
        goal_type: 'general',
        nickname: 'play money'
      )
    end
    let(:mutation_string) { <<-GRAPHQL }
      mutation editGoal($input: EditGoalInput!) {
        editGoal(input: $input) {
          goal {
            id
            nickname
            goalType
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    let(:goal_data) do
      { id: goal.id, nickname: 'Wedding', goal_type: 'wedding' }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: goal_data }, context: ctx)
    end

    it 'should return the expected response' do
      goal = response.data.dig('editGoal', 'goal')
      errors = response.data.dig('editGoal', 'errors')
      expect(errors).to_not be_present
      expect(goal).to be_present
      expect(goal['id']).to_not eq nil
      expect(goal['nickname']).to eq 'Wedding'
      expect(goal['goalType']).to eq 'wedding'
    end
  end
end
