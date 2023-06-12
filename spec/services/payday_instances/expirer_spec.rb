require 'rails_helper'

RSpec.describe PaydayInstances::Expirer do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:paycheck_rule) { create(:paycheck_rule, paycheck: paycheck) }
  let!(:payday_instance) { paycheck_rule.payday_instances.last }

  subject { described_class.new(payday_instance: payday_instance) }

  describe '#process' do
    it 'updates the status to expired' do
      expect(payday_instance.expired?).to eq false
      subject.process
      expect(payday_instance.expired?).to eq true
    end

    it 'only expires pending instances' do
      payday_instance.update(status: 'canceled')
      expect { subject.process }.to_not change(subject.payday_instance, :status)
    end

    it 'sends notifications' do
      expect { subject.process }.to change {
        ActivityEvent.where(
          event: Activity::AutomationPlus::PaydayFailed::EVENT,
          user: account.users
        ).count
      }.by(2)
    end
  end
end
