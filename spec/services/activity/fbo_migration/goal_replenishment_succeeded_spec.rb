require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::FboMigration::GoalReplenishmentSucceeded do
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        account_id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:team) { create :team, members: [user], accounts: [account] }
      let(:title) { '🎉 Your deposit was successful' }
      let(:body) do
        "We moved the money into your goals for you, so it's time for you to start using your brand new account."
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
    end
  end
end
