require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::Enabled do
  let!(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { team.members.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'automation_plus_enabled',
      meta: {
        team_id: team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AutomationPlus::Enabled::EVENT
      ).to eq 'automation_plus_enabled'
    end
  end

  describe '#process' do
    before { team.update(name: 'Lunabear') }

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Your free trial starts today. 💪' }
      let(:body) do
        'Automation+ is now enabled. Your free trial starts today, so tap here to get started.'
      end
      let(:meta) { { :grouping => 'zetaplus', 'team_id' => team.id } }
      let(:expires_at) { 30.days.from_now }
      let(:team) { account.team }
    end

    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user,
          title: '',
          body: '',
          event: ''
        )
      allow(Alert).to receive(:create).and_return OpenStruct.new(id: 123)
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Welcome to Automation+ 💪',
        body:
          'Team Lunabear your free trial starts today! Set up your automations and set your finances on auto pilot.',
        event: 'automation_plus_enabled',
        no_rollup: true,
        priority: 'high',
        meta: {
          :grouping => 'zetaplus',
          'team_id' => team.id,
          :alert_id => 123
        }
      ).and_return creator

      subject.process
    end
  end
end
