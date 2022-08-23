require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Goals::CreateFirstGoal do
  include ActiveJob::TestHelper

  let(:user_team) { create(:team, name: 'Aardvark') }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }

  let(:event) do
    build :activity_event,
          user: user,
          event: described_class::EVENT,
          meta: {
            id: account.id
          }
  end

  let(:joint_push_body) do
    "Set up Team #{user_team.name.possessive} first goal now."
  end
  let(:individual_push_body) do
    "#{user.first_name}, set up your first goal now."
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '.send_push_to?' do
    let!(:user_push_updates) { create :user, push_balance_updates: true }
    let!(:user_with_goal) do
      create :user, :with_account, push_balance_updates: true
    end
    let!(:goal) { create(:goal, account: user_with_goal.main_account) }
    let!(:user_no_updates) { create :user, push_balance_updates: false }

    it 'returns true if user has no goals and wants balance updates' do
      expect(described_class.send_push_to?(user: user_push_updates)).to be true
    end

    it 'returns false if user already has a goal' do
      expect(described_class.send_push_to?(user: user_with_goal)).to be false
    end

    it 'returns false if user does not want balance updates' do
      expect(described_class.send_push_to?(user: user_no_updates)).to be false
    end
  end

  describe '#process' do
    let(:title) { 'Be a goal digger 🏆' }
    let(:body) { joint_push_body }

    context 'if the user doesnt have a matching alert for this goal already' do
      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { { :grouping => 'transaction', 'id' => account.id } }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that schedules a push notification' do
        let(:schedule_date) { 1.day.from_now }
        let(:meta) { { alert_id: alert.id } }
        let(:title) { 'Be a goal digger 🏆' }
        let(:body) { joint_push_body }
      end

      context 'individual accounts copy' do
        before { account.update(account_type: 'individual') }

        it 'returns the correct push title for individual accounts' do
          expect(subject.title).to eq('Set up your first goal now 🏆')
        end

        it 'returns the correct push body for individual accounts' do
          expect(subject.body).to eq(
            "#{account.users.first.first_name}, set up your first goal now."
          )
        end
      end
    end

    context 'if user already has a goal' do
      let!(:goal) { create :goal, creator: user, account: user.main_account }
      it 'does not send an alert' do
        expect { subject.process }.to_not(change { Alert.count })
      end

      it 'does not schedule a push' do
        expect { subject.process }.to_not have_enqueued_job
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
