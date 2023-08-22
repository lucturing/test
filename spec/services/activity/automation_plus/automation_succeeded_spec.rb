require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::AutomationSucceeded do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) do
    create(:automation, name: 'Fancy paycheck', account: account, creator: user)
  end
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_disbursements.create(target: cp, amount_in_cents: 9999_99)
    end
  end
  let!(:automation_instance) { automation_rule.automation_instances.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        automation_instance_id: automation_instance.id,
        team_id: automation_rule.automation.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'automation_succeeded'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '🦾 Fancy paycheck Automation processed' }
      let(:body) do
        "You're all set. We processed your Fancy paycheck automation."
      end
      let(:source) { automation_instance }
      let(:meta) do
        {
          :grouping => 'automationplus',
          'automation_instance_id' => automation_instance.id,
          'team_id' => account.team.id
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '🦾 Fancy paycheck Automation processed' }
      let(:body) do
        "Your Fancy paycheck automation ran successfully. Here's to the autopilot life."
      end
      let(:meta) do
        {
          :grouping => 'automationplus',
          'automation_instance_id' => automation_instance.id,
          'team_id' => account.team.id,
          :alert_id => a_kind_of(Integer)
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    it 'sends an email' do
      expect(AutomationPlusMailer).to receive(:automation_instance_succeeded)
        .with(user: user, automation_instance: automation_instance) {
          double(deliver: true)
        }

      subject.process
    end
  end
end
