require 'rails_helper'

RSpec.describe AutomationRules::Editor do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:automation_rule) do
    pr = create(:automation_rule, automation: automation)
    pr.automation_disbursements.create(target: cp, amount_in_cents: 999_99)
    pr.automation_disbursements.create(target: goal, amount_in_cents: 100_00)
    pr
  end
  let(:goal) { create(:goal, account: account) }
  let(:updated_disbursements) do
    [{ to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 299_99 }]
  end
  subject do
    described_class.new(
      automation_rule: automation_rule,
      disbursements: updated_disbursements,
      editor: user
    )
  end

  describe 'process' do
    context 'for valid params' do
      it 'edits the rule automation' do
        expect(
          automation_rule.automation_disbursements.map { |d|
            [d.target.class.name, d.target.id, d.amount_in_cents]
          }
        ).to match_array(
          [['Counterparty', cp.id, 999_99], ['Goal', goal.id, 100_00]]
        )
        subject.process
        expect(subject.errors).to eq []
        expect(
          automation_rule
            .reload
            .automation_disbursements
            .map { |d| [d.target.class.name, d.target.id, d.amount_in_cents] }
        ).to match_array([['Counterparty', cp.id, 299_99]])
      end
    end

    context 'for disbursements that would exceed limits' do
      let(:updated_disbursements) do
        [
          { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 20_000_00 },
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
        ]
      end

      it 'doesnt change the automation and returns an error' do
        expect { subject.process }.to_not change(
                        automation_rule,
                        :automation_disbursements
                      )
        expect(subject.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 'Sorry, this is over your automation transfer limit of $10,000.00.'
             }
           ]
      end
    end
  end
end
