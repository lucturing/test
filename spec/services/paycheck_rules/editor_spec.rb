require 'rails_helper'

RSpec.describe PaycheckRules::Editor do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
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
  let(:goal) { create(:goal, account: account) }
  let(:updated_disbursements) do
    [
      { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 },
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
    ]
  end
  subject do
    described_class.new(
      paycheck_rule: paycheck_rule,
      disbursements: updated_disbursements,
      editor: user
    )
  end

  describe 'process' do
    context 'for valid params' do
      it 'edits the rule paycheck' do
        expect(
          paycheck_rule.disbursements
        ).to_not match_array updated_disbursements
        subject.process
        expect(subject.errors).to eq []
        expect(paycheck_rule.disbursements).to match_array updated_disbursements
                      .map(&:stringify_keys)
      end
    end

    context 'for disbursements that would exceed limits' do
      let(:updated_disbursements) do
        [
          { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 20_000_00 },
          { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
        ]
      end

      it 'doesnt change the paycheck and returns an error' do
        expect { subject.process }.to_not change(paycheck_rule, :disbursements)
        expect(subject.errors).to eq [
             {
               field: 'amount_in_cents',
               error:
                 "Sorry, this is over your paycheck rule transfer limit for #{paycheck.next_predicted_date.strftime('%m/%d/%Y')}."
             }
           ]
      end
    end
  end
end
