require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::PaydayFailed do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) do
    create(
      :paycheck,
      name: 'Fancy paycheck',
      account: account,
      creator: user,
      amount_in_cents: 2000_00
    )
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
  let!(:payday) { paycheck_rule.payday_instances.first }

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
      let(:title) { '⚠️ Action Required: Update Your Paycheck Automation' }
      let(:body) do
        "We didn't detect a $2,000.00 Fancy paycheck paycheck, so your automation expired. Tap to edit."
      end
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

    it 'sends an email' do
      expect(AutomationPlusMailer).to receive(:payday_automation_failed)
        .with(user: user, payday_instance: payday) { double(deliver: true) }

      subject.process
    end
  end
end
