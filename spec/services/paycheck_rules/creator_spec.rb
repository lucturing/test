require 'rails_helper'

RSpec.describe PaycheckRules::Creator do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:other_account) { create(:account, owners: [user]) }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let(:bill_reserve) { create(:bill_reserve, account: account) }
  let(:not_my_goal) { create(:goal, account: create(:account)) }

  subject do
    described_class.new(
      paycheck: paycheck,
      disbursements: disbursements,
      creator: user
    )
  end

  describe 'process' do
    context 'for valid disbursement locations' do
      let(:disbursements) do
        [
          { to_type: Goal.name, to_id: goal.id, amount_in_cents: 80_00 },
          { to_type: Counterparty.name, to_id: cp.id, amount_in_cents: 40_00 },
          {
            to_type: Account.name,
            to_id: other_account.id,
            amount_in_cents: 20_00
          },
          {
            to_type: BillReserve.name,
            to_id: bill_reserve.id,
            amount_in_cents: 60_00
          }
        ]
      end

      it 'creates a paycheck rule' do
        expect { subject.process }.to change(PaycheckRule, :count).by(1)
        expect(subject.paycheck_rule).to have_attributes(
          disbursements: disbursements.map(&:stringify_keys),
          paycheck_cycle: PaycheckRule::DEFAULT_PAYCHECK_CYCLE,
          paycheck: paycheck
        )
      end

      it 'notifies teammates' do
        expect { subject.process }.to change(ActivityEvent, :count).by(1)
        ae = ActivityEvent.last
        expect(ae.user).to eq account.users.last
        expect(
          ae.event
        ).to eq Activity::AutomationPlus::PaycheckRuleCreated::EVENT
        expect(ae.meta).to eq(
          {
            'async' => true,
            'paycheck_rule_id' => subject.paycheck_rule.id,
            'team_id' => account.team.id
          }
        )
      end
    end

    context 'invalid amounts' do
      let(:disbursements) do
        [
          { to_type: Goal.name, to_id: goal.id, amount_in_cents: 0 },
          { to_type: Counterparty.name, to_id: cp.id }
        ]
      end

      it 'raises errors if any of the amounts are nil or 0' do
        expect { subject.process }.to_not change(PaycheckRule, :count)
        expect(subject.errors).to match_array(
          [
            {
              field: 'amount_in_cents',
              error:
                "Object with id #{goal.id} for type Goal must have an amount > 0"
            },
            {
              field: 'amount_in_cents',
              error:
                "Object with id #{cp.id} for type Counterparty must have an amount > 0"
            }
          ]
        )
      end
    end

    context 'exceeds limits' do
      let(:disbursements) do
        [
          { to_type: Goal.name, to_id: goal.id, amount_in_cents: 100 },
          {
            to_type: Counterparty.name,
            to_id: cp.id,
            amount_in_cents: 20_000_00
          }
        ]
      end

      it 'raises errors if any of the amounts are nil or 0' do
        expect { subject.process }.to_not change(PaycheckRule, :count)
        expect(subject.errors).to match_array(
          [
            {
              field: 'amount_in_cents',
              error:
                'Sorry, this is over your paycheck automation transfer limit of $10,000.00.'
            }
          ]
        )
      end
    end

    context 'for invalid disbursement locations' do
      let(:strangers_account) { create(:account) }
      let(:not_my_cp) { create(:counterparty, creator: create(:user)) }

      let(:disbursements) do
        [
          {
            to_type: Counterparty.name,
            to_id: not_my_cp.id,
            amount_in_cents: 40_00
          },
          {
            to_type: Account.name,
            to_id: strangers_account.id,
            amount_in_cents: 40_00
          }
        ]
      end

      it 'raises an error' do
        expect { subject.process }.to_not change(PaycheckRule, :count)
        expect(subject.errors).to match_array(
          [
            {
              field: 'to_id',
              error:
                "Object with id #{not_my_cp.id} not found for type Counterparty"
            },
            {
              field: 'to_id',
              error:
                "Object with id #{strangers_account.id} not found for type Account"
            }
          ]
        )
      end
    end
  end
end
