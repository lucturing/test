require 'rails_helper'

RSpec.describe AutomationRules::Creator do
  let_it_be(:account) { create(:account, :with_limits) }
  let_it_be(:user) do
    account.users.first.tap { |u| u.update(first_name: 'Apples') }
  end
  let_it_be(:other_account) { create(:account, owners: [user]) }
  let_it_be(:automation) { create(:automation, account: account) }
  let_it_be(:cp) { create(:counterparty, creator: user) }
  let_it_be(:goal) { create(:goal, account: account) }
  let_it_be(:bill_reserve) { create(:bill_reserve, account: account) }
  let_it_be(:not_my_goal) { create(:goal, account: create(:account)) }

  subject do
    described_class.new(
      automation: automation,
      disbursements: disbursements,
      creator: user
    )
  end

  describe 'process' do
    describe 'disbursement ordering' do
      let_it_be(:bill_reserve_1) do
        create(:bill_reserve, nickname: 'A Bill', account: account)
      end
      let_it_be(:bill_reserve_2) do
        create(:bill_reserve, nickname: 'B Bill', account: account)
      end
      let_it_be(:bill_reserve_3) do
        create(:bill_reserve, nickname: 'C Bill', account: account)
      end
      let_it_be(:goal_1) { create(:goal, nickname: 'A Goal', account: account) }
      let_it_be(:goal_2) { create(:goal, nickname: 'B Goal', account: account) }
      let_it_be(:other_account_1) { create(:account, owners: [user]) }
      let_it_be(:other_account_2) do
        create(:counterparty, name: 'B Account', creator: user)
      end
      let_it_be(:other_account_3) do
        create(:counterparty, name: 'C Account', creator: user)
      end

      context 'when priorities are provided' do
        let(:disbursements) do
          [
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_1.id,
              amount_in_cents: 80_00,
              priority: 1
            },
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_2.id,
              amount_in_cents: 40_00,
              priority: 0
            },
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_3.id,
              amount_in_cents: 20_00,
              priority: 2
            },
            {
              to_type: Goal.name,
              to_id: goal_1.id,
              amount_in_cents: 60_00,
              priority: 2
            },
            {
              to_type: Goal.name,
              to_id: goal_2.id,
              amount_in_cents: 40_00,
              priority: 1
            },
            {
              to_type: Account.name,
              to_id: other_account_1.id,
              amount_in_cents: 20_00,
              priority: 2
            },
            {
              to_type: Counterparty.name,
              to_id: other_account_2.id,
              amount_in_cents: 20_00,
              priority: 0
            },
            {
              to_type: Counterparty.name,
              to_id: other_account_3.id,
              amount_in_cents: 20_00,
              priority: 1
            }
          ]
        end

        it 'respects priority order and category order', :aggregate_failures do
          expect { subject.process }.to change(AutomationRule, :count).by(1)
          expect(
            subject.automation_rule.automation_disbursements.pluck(
              :target_id,
              :priority
            )
          ).to eq(
            [
              [bill_reserve_2.id, 1],
              [bill_reserve_1.id, 2],
              [bill_reserve_3.id, 3],
              [goal_2.id, 4],
              [goal_1.id, 5],
              [other_account_2.id, 6],
              [other_account_3.id, 7],
              [other_account_1.id, 8]
            ]
          )
        end
      end

      context 'no priorities provided' do
        let(:disbursements) do
          [
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_1.id,
              amount_in_cents: 80_00
            },
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_2.id,
              amount_in_cents: 40_00
            },
            {
              to_type: BillReserve.name,
              to_id: bill_reserve_3.id,
              amount_in_cents: 20_00
            },
            { to_type: Goal.name, to_id: goal_1.id, amount_in_cents: 60_00 },
            { to_type: Goal.name, to_id: goal_2.id, amount_in_cents: 40_00 },
            {
              to_type: Account.name,
              to_id: other_account_1.id,
              amount_in_cents: 20_00
            },
            {
              to_type: Counterparty.name,
              to_id: other_account_2.id,
              amount_in_cents: 20_00
            },
            {
              to_type: Counterparty.name,
              to_id: other_account_3.id,
              amount_in_cents: 20_00
            }
          ]
        end

        it 'orders by category and name', :aggregate_failures do
          expect { subject.process }.to change(AutomationRule, :count).by(1)
          expect(
            subject
              .automation_rule
              .automation_disbursements
              .map { |d| [d.target.id, d.priority] }
          ).to eq(
            [
              [bill_reserve_1.id, 1],
              [bill_reserve_2.id, 2],
              [bill_reserve_3.id, 3],
              [goal_1.id, 4],
              [goal_2.id, 5],
              [other_account_1.id, 6],
              [other_account_2.id, 7],
              [other_account_3.id, 8]
            ]
          )
        end
      end
    end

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
        expect { subject.process }.to change(AutomationRule, :count).by(1)
        expect(subject.automation_rule).to have_attributes(
          automation_cycle: AutomationRule::DEFAULT_AUTOMATION_CYCLE,
          automation: automation
        )
        expect(
          subject
            .automation_rule
            .automation_disbursements
            .map { |d|
              [
                d.target.class.name,
                d.target.id,
                d.amount_in_cents,
                d.transfer_context
              ]
            }
        ).to match_array(
          [
            [Goal.name, goal.id, 80_00, Transfer::DEFAULT_CONTEXT],
            [Counterparty.name, cp.id, 40_00, Transfer::DEFAULT_CONTEXT],
            [Account.name, other_account.id, 20_00, Transfer::DEFAULT_CONTEXT],
            [
              BillReserve.name,
              bill_reserve.id,
              60_00,
              Transfer::DEFAULT_CONTEXT
            ]
          ]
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
        expect { subject.process }.to_not change(AutomationRule, :count)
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
        expect { subject.process }.to_not change(AutomationRule, :count)
        expect(subject.errors).to match_array(
          [
            {
              field: 'amount_in_cents',
              error:
                'Sorry, this is over your automation transfer limit of $10,000.00.'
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
        expect { subject.process }.to_not change(AutomationRule, :count)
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

    context 'replacing an automation that had child automation(s)' do
      let(:disbursements) do
        [
          {
            to_type: Account.name,
            to_id: other_account.id,
            amount_in_cents: 80_00,
            priority: 1
          }
        ]
      end
      let!(:rule) { create(:automation_rule, automation: automation) }
      let!(:other_account) { create(:account, owners: [user]) }
      let(:old_automation) do
        create(:automation, :with_rules, account: account)
      end
      let!(:original_disbursement) do
        create(
          :automation_disbursement,
          source: old_automation.automation_rules.first,
          amount_in_cents: 100,
          target: other_account
        )
      end
      let!(:child_automation) do
        create(
          :automation,
          :with_rules,
          account: other_account,
          source: original_disbursement
        )
      end

      subject do
        described_class.new(
          automation: automation,
          disbursements: disbursements,
          creator: user,
          automation_id_to_replace: old_automation.id
        )
      end

      it 'does not archive child automations' do
        expect { subject.process }.to_not(
          change { child_automation.reload.deleted_at }
        )
      end

      it 'updates child automation to point to the replacement' do
        expect { subject.process }.to change { child_automation.reload.source }
          .from(original_disbursement)
      end

      context 'if schedule is changing' do
        let(:old_automation) do
          create(
            :automation,
            :with_rules,
            account: account,
            frequency: 'weekly',
            day_one: 1
          )
        end

        it 'updates the schedule of the child automation' do
          expect { subject.process }.to change {
              child_automation.reload.deleted_at
            }
            .from(nil)
            .to(Time)
          expect(automation.child_automations.reload.first).to have_attributes(
            frequency: automation.frequency,
            account: other_account,
            day_one: automation.day_one
          )
        end
      end
    end
  end
end
