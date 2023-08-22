require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::AutomationRuleCreated do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account, creator: user) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_disbursements.create(target: cp, amount_in_cents: 9999_99)
    end
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'automation_rule_created',
      meta: {
        automation_id: automation.id,
        team_id: automation.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AutomationPlus::AutomationRuleCreated::EVENT
      ).to eq 'automation_rule_created'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:event_name) { 'automation_plus_index' }
      let(:title) { 'New Paycheck Automation' }
      let(:body) { "#{user.first_name} created a new automation. Tap to view." }
      let(:meta) do
        {
          :grouping => 'automationplus',
          'team_id' => team.id,
          'automation_id' => automation.id
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
    end
  end
end
