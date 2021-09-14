require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::FboMigration::GoalReplenishmentFailed do
  let(:user) { create :user }
  let(:event) { ActivityEvent.new(user: user, event: described_class::EVENT) }
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    let(:goal_names) { '' }
    it_behaves_like 'an activity that creates an alert' do
      let(:title) do
        '⚠️  Your goal balances were not moved to your new account.'
      end
      let(:body) do
        "There weren't enough funds in your new account to move your #{goal_names}goal balances. Make another deposit to top up your goals!"
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
    end
  end
end
