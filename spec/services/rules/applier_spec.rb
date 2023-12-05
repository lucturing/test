require 'rails_helper'

RSpec.describe Rules::Applier do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', team: account.team)
  end
  let(:tx) { create(:tran, account: account, amount_in_cents: 1234) }
  let(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: {
        'category_id' => category.id
      },
      rule_type: 'category'
    )
  end

  let(:subject) { described_class.new(tx: tx, rule: rule) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'for a category rule' do
      it 'applies the rule' do
        expect(tx.category_id).to_not eq category.id
        subject.process
        expect(tx.reload.category_id).to eq category.id
        expect(tx.applied_rule_ids).to eq [rule.id]
      end

      it 'doesnt apply the rule if the user edited the category on the tx' do
        tx.update(category_editor_id: user.id)
        expect(tx.category_id).to_not eq category.id
        subject.process
        expect(tx.reload.category_id).to_not eq category.id
        expect(tx.applied_rule_ids).to eq []
      end

      it 'doesnt apply the rule if the category no longer exists' do
        expect(rule.deleted_at).to eq nil
        expect(tx.category_id).to_not eq category.id
        category.destroy
        subject.process
        expect(tx.reload.category_id).to_not eq category.id
        expect(tx.applied_rule_ids).to eq []
        expect(rule.reload.deleted_at).to_not eq nil
      end

      context 'for a card category rule' do
        let(:card) { create(:card, :virtual, account: account, user: user) }

        let(:rule) do
          create(
            :rule,
            account_ids: [account.id],
            creator: user,
            source: card,
            effect: {
              'category_id' => category.id
            },
            rule_type: 'card_category'
          )
        end

        it 'applies the rule' do
          expect(tx.category_id).to_not eq category.id
          subject.process
          expect(tx.reload.category_id).to eq category.id
          expect(tx.applied_rule_ids).to eq [rule.id]
        end

        it 'doesnt apply the rule if the user edited the category on the tx' do
          tx.update(category_editor_id: user.id)
          expect(tx.category_id).to_not eq category.id
          subject.process
          expect(tx.reload.category_id).to_not eq category.id
          expect(tx.applied_rule_ids).to eq []
        end
      end
    end

    context 'for a goal rule' do
      let(:goal) { create(:goal, creator: user, account: account) }
      before do
        rule.update(
          effect: {
            'goal_id' => goal.id
          },
          rule_type: 'spend_from_goal'
        )
      end
      context 'credit tx' do
        it 'doesnt apply a credit transaction to the goal' do
          expect(tx.goal_id).to eq nil
          expect(goal.balance_in_cents).to eq 0
          subject.process
          expect(tx.reload.goal_id).to eq nil
          expect(goal.reload.balance_in_cents).to eq 0
        end
      end

      context 'debit tx' do
        before { tx.update(amount_in_cents: -1234) }

        context 'goal has enough balance' do
          before do
            goal.ledger_items.create(
              credit_amount_in_cents: 10_000,
              debit_amount_in_cents: 0,
              ending_balance_in_cents: 10_000,
              source: create(:tran, account: tx.account)
            )
            expect(goal.balance_in_cents).to eq 10_000
            expect(tx.goal_id).to eq nil
          end

          it 'applies a debit transaction to the goal (if enough balance) and adjusts balance' do
            subject.process
            expect(tx.reload.goal_id).to eq goal.id
            expect(goal.reload.balance_in_cents).to eq (10_000 - 1234)
          end

          it 'doesnt apply if the transaction is from a transfer to a subaccount' do
            cp = create(:counterparty, creator: goal.creator)
            xfer =
              create(
                :transfer,
                from: goal,
                to: cp,
                creator: goal.creator,
                amount_in_cents: 100,
                process_on: Date.today
              )
            tx.update(transfer: xfer)
            subject.process
            expect(tx.reload.goal_id).to eq nil
            expect(goal.reload.balance_in_cents).to eq 10_000
          end

          it 'doesnt apply if the transaction is from a check deposit' do
            ck =
              create(
                :check_deposit,
                to: goal,
                account: goal.account,
                creator: goal.creator,
                amount_in_cents: 100
              )
            tx.update(check_deposit: ck)
            subject.process
            expect(tx.reload.goal_id).to eq nil
            expect(goal.reload.balance_in_cents).to eq 10_000
          end
        end

        it 'doesnt apply a debit to the goal w/o enough balance' do
          goal.ledger_items.create(
            credit_amount_in_cents: 1,
            debit_amount_in_cents: 0,
            ending_balance_in_cents: 1,
            source: create(:tran, account: tx.account)
          )
          expect(goal.balance_in_cents).to eq 1
          expect(tx.goal_id).to eq nil
          subject.process
          expect(tx.reload.goal_id).to eq nil
          expect(goal.reload.balance_in_cents).to eq 1
        end
      end
    end

    context 'for a manual (flex) bills rule' do
      let(:bill) do
        create(:bill, creator: user, account: account, reserve_mode: 'manual')
      end

      before do
        bill.bill_payments.first.update(due_date: 2.days.from_now)
        rule.update(
          effect: {
            'bill_id' => bill.id
          },
          rule_type: 'spend_from_bill'
        )
      end
      context 'credit tx' do
        it 'does not apply a credit transaction to the bill or adjusts balance' do
          expect(tx.subaccount_id).to eq nil
          expect(bill.bill_reserve.balance_in_cents).to eq 0
          subject.process
          expect(tx.reload.subaccount_id).to eq nil
          expect(bill.bill_reserve.reload.balance_in_cents).to eq 0
        end
      end

      context 'debit tx' do
        before { tx.update(amount_in_cents: -1234) }

        it 'applies a debit transaction to the bill reserve (if enough balance) and adjusts balance' do
          bill.bill_reserve.ledger_items.create(
            credit_amount_in_cents: 10_000,
            debit_amount_in_cents: 0,
            ending_balance_in_cents: 10_000,
            source: account
          )
          expect(bill.bill_reserve.balance_in_cents).to eq 10_000
          expect(tx.subaccount_id).to eq nil
          subject.process
          expect(tx.reload.subaccount_id).to eq bill.bill_reserve.id
          expect(tx.bill_payment_id).to eq bill.bill_payments.first.id
          expect(bill.bill_reserve.reload.balance_in_cents).to eq (
               10_000 - 1234
             )
        end

        it 'doesnt apply a debit to the bill_reserve w/o enough balance' do
          expect(bill.bill_reserve.balance_in_cents).to eq 0
          expect(tx.subaccount_id).to eq nil
          subject.process
          expect(tx.reload.subaccount_id).to eq nil
          expect(tx.bill_payment_id).to eq nil
          expect(bill.bill_reserve.reload.balance_in_cents).to eq 0
        end

        it 'doesnt apply a debit to an archived bill_reserve but still associates (because its probably in smart now)' do
          bill.bill_reserve.update(archived_at: Time.current)
          expect(bill.bill_reserve.balance_in_cents).to eq 0
          expect(tx.subaccount_id).to eq nil
          subject.process
          expect(tx.reload.subaccount_id).to eq nil
          expect(tx.bill_payment_id).to eq bill.bill_payments.last.id
          expect(bill.bill_reserve.reload.balance_in_cents).to eq 0
        end
      end
    end

    context 'for a bill rule' do
      let!(:bcp) do
        create(:bill_counterparty, creator: user, account: account, tp_id: nil)
      end
      let(:bill) do
        create(
          :bill,
          account: account,
          creator: user,
          starts_on: Date.current,
          amount_in_cents: 10_000,
          frequency: 'monthly',
          day_one: 1.day.from_now.day
        )
      end
      let!(:bp) do
        bill.upcoming_or_uncashed_bill_payments.order(:due_date).first
      end

      before do
        rule.update(
          effect: {
            'bill_id' => bill.id
          },
          rule_type: 'spend_from_bill'
        )
      end

      context 'for a credit tx' do
        it 'doesnt apply a credit to a bill payment' do
          expect(tx.bill_payment_id).to eq nil
          subject.process
          expect(tx.reload.bill_payment_id).to eq nil
        end
      end

      context 'for a debit tx' do
        before { tx.update(amount_in_cents: -1234) }

        it 'applies a clean tx to the next upcoming uncashed bill payment' do
          expect(tx.bill_payment_id).to eq nil
          expect(bp.transaction_appeared_at).to eq nil
          expect(bp.completed?).to be false
          subject.process
          expect(tx.reload.bill_payment_id).to eq bp.id
          expect(bp.reload.transaction_appeared_at).to eq tx.created_at.to_date
          expect(bp.completed?).to be true
        end

        it 'doesnt overwrite a transactions existing bill payment' do
          tx.update(bill_payment_id: 1234)
          subject.process
          expect(tx.reload.bill_payment_id).to eq 1234
        end

        it 'doesnt try to apply if the bill is deleted' do
          Bills::Destroyer.new(bill: bill, user: user).process
          subject.process
          expect(tx.reload.bill_payment_id).to eq nil
        end
      end
    end
  end
end
