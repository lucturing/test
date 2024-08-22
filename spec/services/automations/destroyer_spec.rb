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
    create(
      :automation,
      :active,
      recurring_item_stream: stream,
      account:
    )
  end
  let(:user) { automation.creator }

  subject { described_class.new(automation:, editor: user) }

  describe 'process' do
    context 'for paycheck with no rules' do
      it 'archives it' do
        expect { subject.process }.to change(automation, :deleted_at)
        expect(subject.automation.deleter).to eq user
      end
    end

    context 'for a automation with rules' do
      let!(:rule) { create(:automation_rule, automation:) }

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

      context 'a paycheck stream' do
        let(:automation) do
          create(
            :automation,
            :with_paycheck_stream,
            :active,
            account:
          )
        end

        before do
          automation.source.archive!
        end

        it 'unarchives the paycheck stream' do
          expect { subject.process }.to change {
            automation.source.reload.archived_at
          }.to nil
        end
      end
    end

    context 'for an automation with child automation(s)' do
      let!(:rule) { create(:automation_rule, automation:) }
      let!(:other_account) { create(:account) }
      let!(:original_disbursement) do
        create(
          :automation_disbursement,
          source: rule,
          amount_in_cents: 100,
          target: other_account
        )
      end
      let!(:child_automation) do
        create(
          :automation,
          :active,
          account: other_account,
          source: original_disbursement
        )
      end

      it 'archives child automations' do
        expect { subject.process }.to change {
          child_automation.reload.deleted_at
        }.from(nil).to be_present
      end

      context 'when a replacement automation is provided' do
        subject do
          described_class.new(
            automation:,
            editor: user,
            replacement_automation:
          )
        end
        let(:replacement_automation) do
          create(
            :automation,
            :with_rules,
            recurring_item_stream: stream,
            account:
          )
        end
        let!(:replacement_disbursement) do
          create(
            :automation_disbursement,
            source: replacement_automation.automation_rules.first,
            amount_in_cents: 100,
            target: other_account
          )
        end

        it 'does not archive child automations' do
          expect { subject.process }.to_not(
            change { child_automation.reload.deleted_at }
          )
        end
      end
    end
  end
end
