require 'rails_helper'
include GraphQL::TestHelpers
include ApplicationHelper

describe Mutations::EditGoal do
  let!(:user) { create(:user, :with_account, :with_partner) }
  let!(:partner) { user.onboarding_partner }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) do
    create(
      :goal,
      account: user.main_account,
      creator: user,
      autosave_after_completed: false
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(id: goal.id, nickname: 'hello')).to eq OpenStruct
        .new(
          goal: nil,
          errors: [{ path: %w[attributes user],
                     message: 'must be signed in' }]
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

      describe 'clearing target date' do
        it 'doesnt clear the date if null is provided' do
          expect(goal.target_date).to_not eq nil
          subject.resolve(id: goal.id, target_date: nil)
          expect(goal.reload.target_date).to_not eq nil
        end

        it 'does clear the target date if clear target date is true' do
          expect(goal.target_date).to_not eq nil
          subject.resolve(
            id: goal.id,
            target_date: nil,
            clear_target_date: true
          )
          expect(goal.reload.target_date).to eq nil
        end
      end

      context 'notify the partner of changes to goal target_date or target_amount_in_cents' do
        it 'creates an activity event when target_amount_in_cents is updated' do
          expect do
            subject.resolve(
              id: goal.id,
              target_amount_in_cents: 1337,
              skip_partner_notifications: false
            )
          end.to change {
                   user.activity_events.where(
                     event: 'goal_target_date_and_or_target_amount_updated'
                   ).count
                 }.by(1)
        end

        it 'creates an activity event when target_date is updated' do
          expect do
            subject.resolve(
              id: goal.id,
              target_date: 28.days.from_now,
              skip_partner_notifications: false
            )
          end.to change {
                   user.activity_events.where(
                     event: 'goal_target_date_and_or_target_amount_updated'
                   ).count
                 }.by(1)
        end

        it 'creates an activity event when both target_amount_in_cents and target_date is updated' do
          expect do
            subject.resolve(
              id: goal.id,
              target_amount_in_cents: 1337,
              target_date: 28.days.from_now,
              skip_partner_notifications: false
            )
          end.to change {
                   user.activity_events.where(
                     event: 'goal_target_date_and_or_target_amount_updated'
                   ).count
                 }.by(1)
        end

        it 'wont create an activity event without skip_partner_notifications arg set to false' do
          expect do
            subject.resolve(
              id: goal.id,
              target_amount_in_cents: 1337,
              target_date: 2.days.from_now
            )
          end.to_not(
            change do
              ActivityEvent
               .where(event: 'goal_target_date_and_or_target_amount_updated')
               .count
            end
          )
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
        account:,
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
