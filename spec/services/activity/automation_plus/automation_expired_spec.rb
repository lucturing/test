require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::AutomationPlus::AutomationExpired do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) do
    create(
      :automation,
      name: 'Fancy paycheck',
      account:,
      creator: user,
      amount_in_cents: 200_000,
      source: paycheck_stream
    )
  end
  let(:paycheck_stream) do
    create(:paycheck_stream,
           account:,
           last_occurrence_at: Date.new(2020, 1, 1))
  end
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:automation_rule) do
    create(:automation_rule, automation:).tap do |pr|
      pr.automation_disbursements.create(target: cp, amount_in_cents: 999_999)
    end
  end
  let!(:automation_instance) { automation_rule.automation_instances.first }

  let(:event) do
    ActivityEvent.new(
      user:,
      event: described_class::EVENT,
      meta: {
        automation_id: automation_rule.automation.id,
        team_id: automation_rule.automation.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'automation_expired'
    end
  end

  describe '#process' do
    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '⚠️ Update Fancy paycheck Automation' }
      let(:body) do
        "We've paused your Fancy paycheck automation as the last deposit detected was Jan 1. Tap here to update."
      end
      let(:meta) do
        event.meta.merge(
          grouping: 'automationplus',
          team_id: account.team.id
        )
      end
      let(:priority) { 'high' }
      let(:no_rollup) { true }
    end
  end
end
