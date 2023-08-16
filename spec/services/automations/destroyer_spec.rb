require 'rails_helper'

RSpec.describe Automations::Destroyer do
  let(:account) { create(:account) }
  let(:stream) do
    create(
      :recurring_item_stream,
      source: account,
      flow: 'paycheck',
      archived_at: Time.current
    )
  end
  let(:automation) do
    create(:automation, recurring_item_stream: stream, account: account)
  end
  let(:user) { automation.creator }

  subject { described_class.new(automation: automation, editor: user) }

  describe 'process' do
    context 'for paycheck with no rules' do
      it 'archives it' do
        expect { subject.process }.to change(automation, :deleted_at)
        expect(subject.automation.deleter).to eq user
        expect(subject.automation.recurring_item_stream.archived?).to eq false
      end
    end

    context 'for a automation with rules' do
      let!(:rule) { create(:automation_rule, automation: automation) }

      it 'archives automation rules' do
        destroyer =
          AutomationRules::Destroyer.new(automation_rule: rule, editor: user)
        expect(destroyer).to receive(:process).and_call_original
        expect(AutomationRules::Destroyer).to receive(:new).with(
          automation_rule: rule,
          editor: user
        ).and_return destroyer
        subject.process
      end
    end
  end
end
