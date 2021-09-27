require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::HoldPeriodChanged do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'hold_period_changed',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'We think you’re special 😍' }
      let(:body) do
        'So we gave you a little upgrade. Your transfer and mobile check deposit hold period has been lowered to 2 business days.'
      end
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'We think you’re special 😍' }
      let(:body) { 'So we gave you a little upgrade.' }
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'alerts',
          'id' => account.id,
          :team_id => user_team.id
        }
      end
    end

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'Make a deposit' }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
