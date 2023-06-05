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
        team_id: team.id,
        feature_access_id: feature_access.id
      }
    )
  end

  let!(:feature_access) do
    create(
      :feature_access,
      feature: TeamFeature.find_or_create_by(name: 'paycheck_automation'),
      owner: team
    )
  end
  let!(:waitlist_signup) do
    create(
      :waitlist_signup,
      waitlist: Waitlist.find_or_create_by(name: 'automation_plus'),
      member: team,
      metadata: {
        'groupType': 'individual',
        'plan': 'monthly',
        'pricing': 299
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AutomationPlus::Enabled::EVENT
      ).to eq 'automation_plus_enabled'
    end
  end

  describe '#process' do
    before { team.update(name: 'Lunabear') }

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Welcome to Automation+ 🦾' }
      let(:body) do
        'Team Lunabear, your free trial starts today! Set up your automation and set your finances on autopilot.'
      end
      let(:meta) do
        {
          :grouping => 'zetaplus',
          'team_id' => team.id,
          'feature_access_id' => feature_access.id
        }
      end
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
        title: 'Your free trial starts today. 🦾',
        body: 'Automation+ is now enabled! Tap here to get started.',
        event: 'automation_plus_enabled',
        no_rollup: true,
        priority: 'high',
        meta: {
          :grouping => 'zetaplus',
          'team_id' => team.id,
          :alert_id => 123,
          'feature_access_id' => feature_access.id
        }
      ).and_return creator

      subject.process
    end

    it 'sends an email to the user' do
      expect(AutomationPlusMailer).to receive(:enabled).with(
        user: user,
        feature_access: feature_access,
        group_type: 'individual',
        plan: 'monthly',
        pricing: 299
      ).and_return double(deliver_later: true)
      subject.process
    end
  end
end
