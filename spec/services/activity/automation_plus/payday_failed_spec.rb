require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::PaydayFailed do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) do
    create(:paycheck, name: 'Fancy paycheck', account: account, creator: user)
  end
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
  let!(:payday) do
    create(
      :payday_instance,
      paycheck: paycheck,
      process_on: 1.day.from_now,
      paycheck_rule: paycheck_rule
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: described_class::EVENT,
      meta: {
        payday_id: payday.id,
        team_id: paycheck_rule.paycheck.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'payday_failed'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { '⚠️ We didn’t detect a Fancy paycheck paycheck' }
      let(:body) { 'Tap here for more info.' }
      let(:source) { payday }
      let(:meta) do
        {
          :grouping => 'automationplus',
          'payday_id' => payday.id,
          'team_id' => account.team.id
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ We didn’t detect a Fancy paycheck paycheck' }
      let(:body) { 'Tap here for more info.' }
      let(:meta) do
        {
          :grouping => 'automationplus',
          'payday_id' => payday.id,
          'team_id' => account.team.id,
          :alert_id => a_kind_of(Integer)
        }
      end
      let(:expires_at) { 2.weeks.from_now }
      let(:team) { account.team }
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end

    # AutomationPlusMailer
    it 'sends an email' do
      expect(AutomationPlusMailer).to receive(:payday_automation_failed)
        .with(user: user, payday_instance: payday) { double(deliver: true) }

      subject.process
    end
  end
end
