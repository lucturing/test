require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditGoal do
  let!(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, user_ids: [user.id], creator: user) }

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

      describe 'changing auto_amount_in_cents' do
        it 'updates the amount when provided' do
          expect(goal.auto_amount_in_cents).to_not eq 123
          resp = subject.resolve(id: goal.id, auto_amount_in_cents: 123)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.auto_amount_in_cents).to eq 123
        end

        it 'updates the amount when nil is provided' do
          orig = goal.auto_amount_in_cents
          expect(goal.auto_amount_in_cents).to_not eq nil
          resp = subject.resolve(id: goal.id, auto_amount_in_cents: nil)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.auto_amount_in_cents).to eq orig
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

      describe 'changing autosave' do
        it 'updates to true when provided' do
          expect(goal.autosave).to_not eq true
          resp = subject.resolve(id: goal.id, autosave: true)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.autosave).to eq true
        end

        it 'doesnt update true to nil when provided' do
          goal.update(autosave: true)
          resp = subject.resolve(id: goal.id, autosave: nil)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.autosave).to eq true
        end

        it 'updates to false when provided' do
          goal.update(autosave: true)
          resp = subject.resolve(id: goal.id, autosave: false)
          expect(resp.goal.id).to eq goal.id
          expect(resp.errors).to be_empty
          expect(goal.reload.autosave).to eq false
        end
      end

      context 'autosave validation' do
        describe 'update to weekly' do
          it 'updates successfully when valid' do
            expect(goal.auto_frequency).to_not eq 'weekly'
            resp =
              subject.resolve(
                id: goal.id, auto_frequency: 'weekly', auto_day_one: 1
              )
            expect(resp.goal.id).to eq goal.id
            expect(resp.errors).to be_empty
            expect(goal.reload.auto_frequency).to eq 'weekly'
            expect(goal.reload.auto_day_one).to eq 1
          end

          it 'returns an error if invalid without saving' do
            expect(goal.auto_frequency).to_not eq 'weekly'
            resp =
              subject.resolve(
                id: goal.id, auto_frequency: 'weekly', auto_day_one: 8
              )
            expect(resp.goal.id).to eq goal.id
            expect(resp.errors).to eq [
                 {
                   path: %w[attributes autoDayOne],
                   message: 'must be between 1 and 7'
                 }
               ]
            expect(goal.reload.auto_frequency).to_not eq 'weekly'
            expect(goal.reload.auto_day_one).to_not eq 1
          end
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
      end
    end

    describe '#should_validate_autosave' do
      it 'returns true if any of the expected attrs changed' do
        expect(
          subject.should_validate_autosave(goal, { auto_frequency: 'monthly' })
        ).to eq true
        expect(
          subject.should_validate_autosave(goal, { auto_day_one: 40 })
        ).to eq true
        expect(
          subject.should_validate_autosave(goal, { auto_day_two: 40 })
        ).to eq true
        expect(
          subject.should_validate_autosave(goal, { auto_month_one: 13 })
        ).to eq true
        expect(
          subject.should_validate_autosave(goal, { auto_month_two: 13 })
        ).to eq true
      end
    end
  end

  describe 'integration' do
    let!(:goal) do
      create(
        :goal,
        user_ids: [user.id],
        creator: user,
        goal_type: 'general',
        nickname: 'play money'
      )
    end
    let(:mutation_string) do
      <<-GRAPHQL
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
    end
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
