require 'rails_helper'

RSpec.describe AutomationInstances::Expirer do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let(:automation_rule) { create(:automation_rule, automation: automation) }
  let!(:automation_instance) { automation_rule.automation_instances.last }

  subject { described_class.new(automation_instance: automation_instance) }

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
