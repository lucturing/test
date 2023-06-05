require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::PaydayDelayed do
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
      expect(described_class::EVENT).to eq 'payday_delayed'
    end
  end

  describe '#process' do
    it 'sends an email' do
      expect(AutomationPlusMailer).to receive(:payday_automation_delayed)
        .with(user: user, payday_instance: payday) { double(deliver: true) }

      subject.process
    end
  end
end
