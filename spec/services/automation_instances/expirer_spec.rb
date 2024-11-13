require 'rails_helper'

RSpec.describe AutomationInstances::Expirer do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account:) }
  let(:automation_rule) { create(:automation_rule, automation:) }
  let!(:automation_instance) { automation_rule.automation_instances.last }

  subject { described_class.new(automation_instance:) }

  describe '#process' do
    it 'updates the status to expired' do
      expect(automation_instance.expired?).to eq false
      subject.process
      expect(automation_instance.expired?).to eq true
    end

    it 'only expires pending instances' do
      automation_instance.update(status: 'canceled')
      expect { subject.process }.to_not change(
        subject.automation_instance,
        :status
      )
    end

    context 'when the automation triggering transfer is pending settlement' do
      let(:automation) do
        create(:automation, account:, source: recurring_transfer)
      end
      let(:recurring_transfer) do
        create(:recurring_transfer, :skip_create_next_transfer)
      end

      let(:transfer) do
        create(:transfer,
               status: Transfer::SENT_STATUS,
               recurring_transfer:,
               process_on: automation_instance.process_on,
               scheduled_settlement: 2.days.from_now)
      end
      let!(:tx) { create(:tran, :pending, transfer:) }

      it 'does not expire the automation instance' do
        expect { subject.process }.to_not change(
          subject.automation_instance,
          :status
        )
      end
    end

    context 'when the automation triggering transfer is errored' do
      let(:automation) do
        create(:automation, account:, source: recurring_transfer)
      end
      let(:recurring_transfer) do
        create(:recurring_transfer, :skip_create_next_transfer)
      end

      let!(:transfer) do
        create(:transfer,
               status: Transfer::ERRORED_STATUS,
               recurring_transfer:,
               process_on: automation_instance.process_on,
               scheduled_settlement: 2.days.from_now)
      end

      it 'expires the automation instance' do
        expect { subject.process }.to change(
          subject.automation_instance,
          :status
        ).from('pending').to('expired')
      end
    end

    it 'sends notifications' do
      expect { subject.process }.to change {
        ActivityEvent.where(
          event: Activity::AutomationPlus::AutomationFailed::EVENT,
          user: account.users
        ).count
      }.by(2)
    end
  end
end
