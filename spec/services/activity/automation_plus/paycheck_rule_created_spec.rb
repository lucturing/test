require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::PaycheckRuleCreated do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account, creator: user) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:paycheck_rule) do
    create(
      :paycheck_rule,
      paycheck: paycheck,
      disbursements: [
        { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 }
      ]
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'paycheck_rule_created',
      meta: {
        paycheck_rule_id: paycheck_rule.id,
        team_id: paycheck_rule.paycheck.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::AutomationPlus::PaycheckRuleCreated::EVENT
      ).to eq 'paycheck_rule_created'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'New Paycheck Automation' }
      let(:body) { "#{user.first_name} created a new automation. Tap to view." }
      let(:meta) do
        {
          'paycheck_rule_id' => paycheck_rule.id,
          :grouping => 'automationplus',
          'team_id' => team.id,
          :paycheck_id => paycheck.id
        }
      end
      let(:expires_at) { 2.weeks.from_now }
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
        title: 'New Paycheck Automation',
        body: "#{user.first_name} created a new automation. Tap to view.",
        event: 'paycheck_rule_created',
        no_rollup: true,
        priority: 'high',
        meta: {
          'paycheck_rule_id' => paycheck_rule.id,
          :grouping => 'automationplus',
          'team_id' => account.team.id,
          :alert_id => 123,
          :paycheck_id => paycheck.id
        }
      ).and_return creator

      subject.process
    end
  end
end
