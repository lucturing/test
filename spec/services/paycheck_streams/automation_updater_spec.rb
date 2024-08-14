require 'rails_helper'

RSpec.describe PaycheckStreams::AutomationUpdater do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) do
    create(:automation, account:, source: paycheck_stream,
                        amount_in_cents: 100_000)
  end
  let(:automation_rule) { create(:automation_rule, automation:) }
  let!(:automation_instance) do
    automation_rule.automation_instances.last.tap do |ai|
      ai.update(process_on: 2.days.from_now.to_date)
    end
  end
  let(:paycheck_stream) { create(:paycheck_stream, account:) }
  let!(:datum) do
    create :incoming_ach_datum, account:, paycheck_stream:,
                                amount_in_cents:, effective_date:
  end
  subject { described_class.new(paycheck_stream:) }

  describe '#process' do
    context 'when nothing is changing' do
      let(:amount_in_cents) { 100_000 }
      let(:effective_date) { 2.days.from_now.to_date }

      it 'does not change anything' do
        expect { subject.process }.to_not(change do
          [
            automation.amount_in_cents,
            automation_instance.reload.process_on

          ]
        end)
      end
    end

    context 'when the amount is changing' do
      let(:amount_in_cents) { 200_000 }
      let(:effective_date) { 2.days.from_now.to_date }

      it 'updates the amount' do
        expect { subject.process }.to(
          change { automation.reload.amount_in_cents }.to(amount_in_cents)
        )
      end
    end

    context 'when the effective date is changing' do
      let(:amount_in_cents) { 100_000 }
      let(:effective_date) { 3.days.from_now.to_date }

      it 'updates the effective date' do
        expect { subject.process }.to(
          change { automation_instance.reload.process_on }.to(effective_date)
        )
      end
    end
  end
end
