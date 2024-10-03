require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditTransaction do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }

  let_it_be(:new_cat) do
    create(:category, team: account.team, name: 'Bojangles')
  end
  let_it_be(:tx) { create(:tran, account:, amount_in_cents: -1234) }
  let_it_be(:partner_tx) { create(:tran, account:) }
  let_it_be(:disallowed_tx) { create(:tran) }

  let_it_be(:bill) do
    create(
      :bill,
      frequency: 'monthly',
      day_one: 1,
      account:,
      starts_on: 1.month.ago
    )
  end
  let(:bp) { bill.bill_payments.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: tx.id)).to eq OpenStruct.new(
        transaction: nil,
        errors: [{ path: %w[attributes user], message: 'must be logged in' }]
      )
    end
  end

  context 'with a logged in user' do
    it 'returns an error if the user doesnt have access to the transaction' do
      expect(subject.resolve(id: disallowed_tx.id)).to eq OpenStruct.new(
        transaction: nil,
        errors: [{ path: %w[attributes id], message: 'does not exist' }]
      )
    end

    it 'returns an error if the transaction doesnt exist' do
      expect(subject.resolve(id: 12_345)).to eq OpenStruct.new(
        transaction: nil,
        errors: [{ path: %w[attributes id], message: 'does not exist' }]
      )
    end

    it 'doesnt return an error when editing a partner transaction' do
      expect(subject.resolve(id: partner_tx.id)).to eq OpenStruct.new(
        transaction: partner_tx,
        errors: []
      )
    end

    it 'doesnt do additional operations if an idempotent operation already occurred' do
      expect(tx.name).to_not eq 'new name'
      ikey = 'abc123'
      subject.resolve(id: tx.id, name: 'new name', ikey:)
      expect(tx.reload.name).to eq 'new name'
      subject.resolve(id: tx.id, name: 'new name2', ikey:)
      expect(tx.reload.name).to eq 'new name' # dont make changes after
    end

    describe 'editing the transaction name' do
      it 'successfully updates the name when provided' do
        expect(tx.name).to_not eq 'new name'
        subject.resolve(id: tx.id, name: 'new name')
        expect(tx.reload.name).to eq 'new name'
      end

      it 'doesnt modify the name when nil is provided' do
        expected = tx.name
        subject.resolve(id: tx.id, name: nil)
        expect(tx.reload.name).to eq expected
      end

      it 'doesnt modify the name when empty string is provided' do
        expected = tx.name
        subject.resolve(id: tx.id, name: '')
        expect(tx.reload.name).to eq expected
      end
    end

    describe 'editing the category' do
      let_it_be(:rule) do
        Rules::Creator.new(tx:, rule_type: 'category', user:).create
      end

      it 'successfully updates the category when provided' do
        expect(tx.category_name).to_not eq new_cat.name
        subject.resolve(id: tx.id, category_id: new_cat.id)
        expect(tx.reload.category).to eq new_cat
      end

      it 'successfully updates the category applied by a rule and clears the rule' do
        tx.update(applied_rule_ids: [rule.id])
        expect(tx.category_name).to_not eq new_cat.name
        expect(tx.reload.applied_rules).to eq [rule]

        expect { subject.resolve(id: tx.id, category_id: new_cat.id) }.to(
          change { [tx.reload.category, tx.applied_rules] }.to([new_cat, []])
        )
      end

      it 'doesnt modify the category when nil is provided' do
        expected = tx.category
        subject.resolve(id: tx.id, category_id: nil)
        expect(tx.reload.category).to eq expected
      end

      it 'doesnt modify the category when empty string is provided' do
        expected = tx.category
        subject.resolve(id: tx.id, category_id: '')
        expect(tx.reload.category).to eq expected
      end
    end

    describe 'engaging with a bill payment' do
      before { tx.update(amount_in_cents: -1234) }

      it 'raises an error if the provided id isnt a bill the account has access to' do
        expect(
          subject.resolve(id: tx.id, bill_payment_id: '123')
        ).to eq OpenStruct.new(
          transaction: tx,
          errors: [
            {
              path: %w[attributes billPaymentId],
              message: 'That payment could not be found'
            }
          ]
        )
      end

      context 'with a bill id' do
        it 'associates the tx to the bill payment' do
          expect(bp.transaction_appeared_at).to eq nil
          r = subject.resolve(id: tx.id, bill_id: bill.id)
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq []
          expect(r.transaction.bill_payment_id).to eq bp.id
          expect(r.transaction.spend_from_editor_id).to eq user.id
          expect(bp.reload.transaction_appeared_at).to_not eq nil
        end
      end

      context 'with a bill payment id (DEPRECATE)' do
        it 'associates the tx to the bill payment' do
          expect(bp.transaction_appeared_at).to eq nil
          r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq []
          expect(r.transaction.bill_payment_id).to eq bp.id
          expect(r.transaction.spend_from_editor_id).to eq user.id
          expect(bp.reload.transaction_appeared_at).to_not eq nil
        end

        context 'with a flex reserve' do
          let_it_be(:bill) do
            create(:bill, creator: user, account:, reserve_mode: 'manual')
          end
          let_it_be(:reserve) { bill.bill_reserve }

          before_all do
            reserve.ledger_items.create(
              credit_amount_in_cents: 10_000,
              debit_amount_in_cents: 0,
              ending_balance_in_cents: 10_000,
              source: account
            )
          end

          it 'associates the tx to the bill payment' do
            expect(bp.transaction_appeared_at).to eq nil
            r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
            expect(r.transaction.id).to eq tx.id
            expect(r.errors).to eq []
            expect(r.transaction.bill_payment_id).to eq bp.id
            expect(r.transaction.spend_from_editor_id).to eq user.id
            expect(bp.reload.transaction_appeared_at).to_not eq nil
          end

          it 'creates appropriate ledger items' do
            expect do
              subject.resolve(id: tx.id, bill_payment_id: bp.id)
            end.to change { reserve.ledger_items.count }.from(1).to(2)
          end

          context 'subaccount balance is nsf' do
            before_all do
              reserve.ledger_items.create(
                credit_amount_in_cents: 0,
                debit_amount_in_cents: 900_00,
                ending_balance_in_cents: 10_00,
                source: account
              )
            end

            it 'does not change the tx' do
              expect { subject.resolve(id: tx.id, bill_payment_id: bp.id) }
                .to_not(
                  change do
                    [
                      reserve.ledger_items.count,
                      tx.reload.subaccount_id,
                      tx.bill_payment_id
                    ]
                  end
                )
            end

            it 'responds with errors' do
              expect(
                subject.resolve(id: tx.id, bill_payment_id: bp.id).errors
              ).to eq [
                {
                  message:
                    'Cannot be associated - transaction amount exceeds bill reserve balance',
                  path: %w[attributes tx]
                }
              ]
            end
          end
        end

        it 'raises an error if the bill payment is already associated to a transaction' do
          tx2 = create(:tran, account:, bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: 1.day.ago)
          r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq [
            {
              path: %w[attributes billPaymentId],
              message: 'That payment is already associated with a transaction'
            }
          ]
          expect(r.transaction.bill_payment_id).to eq nil
        end

        it 'raises an error if the bill payment is an actually paid bill that isnt associated' do
          bp.update(
            payable: true,
            transfer: create(:transfer, transaction_appeared_at: Time.current)
          )
          r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq [
            {
              path: %w[attributes billPaymentId],
              message:
                'That payment was directly paid and cannot be associated manually'
            }
          ]
          expect(r.transaction.bill_payment_id).to eq nil
        end

        it 'allows changing from one bill payment to another' do
          bp.update(due_date: 1.month.ago)
          bill.create_upcoming_payments
          bp2 = bill.bill_payments.order(:due_date).last
          expect(bp2.id).to_not eq bp.id
          tx.update(bill_payment_id: bp.id)
          expect(bp.reload.trans.count).to eq 1
          r = subject.resolve(id: tx.id, bill_payment_id: bp2.id)
          expect(tx.reload.bill_payment_id).to eq bp2.id
          expect(tx.spend_from_editor_id).to eq user.id
          expect(bp.reload.trans.count).to eq 0
        end

        it 'allows changing from one bill payment (assigned by rule) to another and removes the rule effect' do
          bill2 =
            create(
              :bill,
              frequency: 'monthly',
              day_one: 1,
              creator: user,
              account:,
              starts_on: 1.month.ago
            )
          bp.update(due_date: 1.month.ago)
          bp2 = bill2.bill_payments.order(:due_date).last
          expect(bp2.id).to_not eq bp.id
          tx.update(bill_payment_id: bp.id)
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])
          expect(bp.reload.trans.count).to eq 1
          r = subject.resolve(id: tx.id, bill_payment_id: bp2.id)
          expect(tx.reload.bill_payment_id).to eq bp2.id
          expect(bp.reload.trans.count).to eq 0
          expect(tx.applied_rule_ids).to eq []
          expect(tx.spend_from_editor_id).to eq user.id
        end

        it 'allows changing from one bill payment (assigned by rule) to another and not remove the rule effect if same bill' do
          bp.update(due_date: 1.month.ago)
          bill.create_upcoming_payments
          bp2 = bill.bill_payments.order(:due_date).last
          expect(bp2.id).to_not eq bp.id
          tx.update(bill_payment_id: bp.id)
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])
          expect(bp.reload.trans.count).to eq 1

          r = subject.resolve(id: tx.id, bill_payment_id: bp2.id)

          expect(tx.reload.bill_payment_id).to eq bp2.id
          expect(bp.reload.trans.count).to eq 0
          expect(tx.applied_rule_ids).to eq [rule.id]
        end

        it 'disassociates the bill payment if specified' do
          tx.update(bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: 1.day.ago)
          expect(bp.reload.status).to eq 'completed'
          r =
            subject.resolve(
              id: tx.id,
              bill_payment_id: nil,
              clear_bill_payment: true
            )
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq []
          expect(r.transaction.bill_payment_id).to eq nil
          expect(bp.reload.transaction_appeared_at).to eq nil
          expect(bp.reload.status).to eq 'processed'
          expect(tx.reload.spend_from_editor_id).to eq user.id
        end

        context 'when tagged to a flex bill' do
          let_it_be(:bill) do
            create(:bill, creator: user, account:, reserve_mode: 'manual')
          end
          let(:reserve) { bill.bill_reserve }

          before do
            reserve.ledger_items.create(
              credit_amount_in_cents: 10_000,
              debit_amount_in_cents: 0,
              ending_balance_in_cents: 10_000,
              source: account
            )
            Transactions::SubaccountAdjuster.new(tx:, subaccount: reserve)
                                            .apply
          end

          it 'disassociates the bill payment if specified' do
            tx.update(bill_payment_id: bp.id)
            bp.update(transaction_appeared_at: 1.day.ago)
            expect(bp.reload.status).to eq 'completed'
            expect(tx.subaccount_id).to eq reserve.id
            r =
              subject.resolve(
                id: tx.id,
                bill_payment_id: nil,
                clear_bill_payment: true
              )
            expect(r.transaction.id).to eq tx.id
            expect(r.transaction.subaccount_id).to be nil
            expect(r.errors).to eq []
            expect(r.transaction.bill_payment_id).to eq nil
            expect(bp.reload.transaction_appeared_at).to eq nil
            expect(bp.reload.status).to eq 'processed'
            expect(tx.reload.spend_from_editor_id).to eq user.id
          end
        end

        it 'disassociates the bill payment if specified (by a rule) and clears the rule' do
          tx.update(bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: 1.day.ago)
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])
          r =
            subject.resolve(
              id: tx.id,
              bill_payment_id: nil,
              clear_bill_payment: true
            )
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq []
          expect(r.transaction.bill_payment_id).to eq nil
          expect(bp.reload.transaction_appeared_at).to eq nil
          expect(tx.reload.applied_rule_ids).to eq []
          expect(tx.spend_from_editor_id).to eq user.id
        end

        it 'doesnt disassociate a bill payment thats an actual payment transaction' do
          tx.update(bill_payment_id: bp.id)
          bp.update(
            transaction_appeared_at: 1.day.ago,
            transfer: create(:transfer, transaction_appeared_at: 1.day.ago)
          )
          r =
            subject.resolve(
              id: tx.id,
              bill_payment_id: nil,
              clear_bill_payment: true
            )
          expect(r.transaction.id).to eq tx.id
          expect(r.errors).to eq [
            {
              path: %w[attributes billPaymentId],
              message:
                'This transaction cannot be unassociated from a directly paid bill payment.'
            }
          ]
          expect(r.transaction.bill_payment_id).to eq bp.id
          expect(bp.reload.transaction_appeared_at).to_not eq nil
        end
      end
    end

    describe 'engaging with a goal' do
      let_it_be(:goal) do
        create(:goal, account:, creator: user).tap do |g|
          g.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 10_000,
            ending_balance_in_cents: 10_000
          )
        end
      end
      before { tx.update(amount_in_cents: -500) }

      it 'runs the goal adjuster apply if associating to a valid goal' do
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, subaccount_id: goal.id)
        expect(r.transaction.subaccount_id).to eq goal.id
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'returns an error if the goal doesnt belong to the users the account is associated with' do
        goal.update(account: create(:account))
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, subaccount_id: goal.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
          {
            path: %w[attributes subaccountId],
            message: 'That subaccount could not be found'
          }
        ]
      end

      it 'returns an error if the transaction is a credit' do
        tx.update(amount_in_cents: 500)
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, subaccount_id: goal.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
          {
            path: %w[attributes id],
            message:
              "Credit transactions can't be applied directly to a goal. Please transfer funds instead."
          }
        ]
      end

      it 'unassociates a transaction with a goal' do
        tx.update(goal_id: goal.id)
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, clear_goal: true)
        expect(r.transaction.subaccount_id).to eq nil
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'disassociates the goal if specified (by a rule) and clears the rule' do
        tx.update(subaccount_id: goal.id)
        rule =
          Rules::Creator.new(tx:, rule_type: 'spend_from_goal', user:)
                        .create
        tx.update(applied_rule_ids: [rule.id])
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, clear_goal: true)
        expect(r.transaction.subaccount_id).to eq nil
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a goal to a payment' do
        tx.update(goal_id: goal.id)
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq nil
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a goal a rule applied to a payment and clear the rule' do
        tx.update(subaccount_id: goal.id)
        rule =
          Rules::Creator.new(tx:, rule_type: 'spend_from_goal', user:)
                        .create
        tx.update(applied_rule_ids: [rule.id])
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq nil
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a payment to a goal' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: Time.current)
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        r = subject.resolve(id: tx.id, subaccount_id: goal.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq goal.id
        expect(r.transaction.bill_payment_id).to eq nil
        expect(bp.reload.transaction_appeared_at).to eq nil
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a payment a rule applied to a goal' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: Time.current)
        rule =
          Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                        .create
        tx.update(applied_rule_ids: [rule.id])
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga
        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, subaccount_id: goal.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq goal.id
        expect(r.transaction.bill_payment_id).to eq nil
        expect(bp.reload.transaction_appeared_at).to eq nil
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.spend_from_editor_id).to eq user.id
      end

      it 'doesnt unassociate a transaction from a goal thats from a transfer' do
        tx.update(subaccount_id: goal.id, transfer_id: 123)
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, clear_goal: true)
        expect(r.transaction.id).to eq tx.id
        expect(r.transaction.subaccount_id).to eq goal.id
        expect(r.errors).to eq [
          {
            path: %w[attributes goalId],
            message:
              "You can't unassociate from that goal. This transaction is from a transfer to that goal."
          }
        ]
      end
    end

    describe 'engaging with a bill reserve' do
      let_it_be(:bill_reserve) do
        create(:bill_reserve, account:, creator: user).tap do |g|
          g.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 10_000,
            ending_balance_in_cents: 10_000
          )
        end
      end
      before { tx.update(amount_in_cents: -500) }

      it 'runs the subaccount adjuster apply if associating to a valid bill reserve' do
        adjuster =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(adjuster).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return adjuster
        r = subject.resolve(id: tx.id, subaccount_id: bill_reserve.id)
        expect(r.transaction.subaccount_id).to eq bill_reserve.id
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'returns an error if the reserve doesnt belong to the users the account is associated with' do
        bill_reserve.update(account: create(:account))
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, subaccount_id: bill_reserve.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
          {
            path: %w[attributes subaccountId],
            message: 'That subaccount could not be found'
          }
        ]
      end

      it 'returns an error if the transaction is a credit' do
        tx.update(amount_in_cents: 500)
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, subaccount_id: bill_reserve.id)
        expect(r.transaction.id).to eq tx.id
        expect(r.errors).to eq [
          {
            path: %w[attributes id],
            message:
              "Credit transactions can't be applied directly to a bill reserve. Please transfer funds instead."
          }
        ]
      end

      it 'unassociates a transaction with a bill reserve' do
        tx.update(subaccount_id: bill_reserve.id)
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga
        r = subject.resolve(id: tx.id, clear_subaccount: true)
        expect(r.transaction.subaccount_id).to eq nil
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'disassociates the bill reserve if specified (by a rule) and clears the rule' do
        tx.update(subaccount_id: bill_reserve.id)
        rule =
          Rules::Creator.new(
            tx:,
            rule_type: 'spend_from_subaccount',
            user:
          ).create

        tx.update(applied_rule_ids: [rule.id])
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga

        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, clear_subaccount: true)
        expect(r.transaction.subaccount_id).to eq nil
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a bill_reserve to a payment' do
        tx.update(subaccount: bill_reserve)
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq nil
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a bill_reserve a rule applied to a payment and clear the rule' do
        tx.update(subaccount: bill_reserve)
        rule =
          Rules::Creator.new(
            tx:,
            rule_type: 'spend_from_subaccount',
            user:
          ).create
        tx.update(applied_rule_ids: [rule.id])
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:revert).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga
        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, bill_payment_id: bp.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount).to eq nil
        expect(r.transaction.bill_payment_id).to eq bp.id
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a payment to a bill_reserve' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: Time.current)
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga
        r = subject.resolve(id: tx.id, subaccount_id: bill_reserve.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount_id).to eq bill_reserve.id
        expect(r.transaction.bill_payment_id).to eq nil
        expect(bp.reload.transaction_appeared_at).to eq nil
        expect(tx.reload.spend_from_editor_id).to eq user.id
      end

      it 'will swap from a payment a rule applied to a bill_reserve' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: Time.current)
        rule =
          Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                        .create
        tx.update(applied_rule_ids: [rule.id])
        ga =
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: bill_reserve
        ).and_return ga
        expect(tx.reload.applied_rule_ids).to eq [rule.id]
        r = subject.resolve(id: tx.id, subaccount_id: bill_reserve.id)
        expect(r.errors).to eq []
        expect(r.transaction.subaccount).to eq bill_reserve
        expect(r.transaction.bill_payment_id).to eq nil
        expect(bp.reload.transaction_appeared_at).to eq nil
        expect(tx.reload.applied_rule_ids).to eq []
        expect(tx.spend_from_editor_id).to eq user.id
      end

      it 'doesnt unassociate a transaction from a bill_reserve thats from a transfer' do
        tx.update(subaccount_id: bill_reserve.id, transfer_id: 123)
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        r = subject.resolve(id: tx.id, clear_subaccount: true)
        expect(r.transaction.id).to eq tx.id
        expect(r.transaction.subaccount_id).to eq bill_reserve.id
        expect(r.errors).to eq [
          {
            path: %w[attributes subaccountId],
            message:
              "You can't unassociate from that bill reserve. This transaction is from a transfer to that bill reserve."
          }
        ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation editTransaction($input: EditTransactionInput!) {
          editTransaction(input: $input) {
            transaction {
              id
            account {
              id
            }
            amountInCents
            categoryName
            category {
              id
              name
              grouping
            }
            comments {
              id
            }
            displayDate
            description
            goal {
              id
            }
            name
            occurredAt
            ownership
            pending
            transfer {
              id
            }
            transferCompletionEstimate
            }
            errors {
              path
              message
            }
          }
        }
    GRAPHQL

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: tx.id,
              name: 'integration name',
              category_id: new_cat.id
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        t = OpenStruct.new(response.data['editTransaction']['transaction'])
        expect(t.id).to eq tx.id.to_s
        expect(t.account).to eq({ 'id' => account.id.to_s })
        expect(t.amountInCents).to eq tx.amount_in_cents
        expect(t.category).to eq(
          {
            'id' => new_cat.id.to_s,
            'name' => new_cat.name,
            'grouping' => new_cat.grouping
          }
        )
        expect(t.categoryName).to eq new_cat.name
        expect(t.comments).to eq []
        expect(t.displayDate).to eq tx.display_date&.iso8601
        expect(t.description).to eq tx.description
        expect(t.goal).to eq nil
        expect(t.name).to eq 'integration name'
        expect(t.occurredAt).to eq tx.occurred_at.to_date.iso8601
        expect(t.ownership).to eq 'shared'
        expect(t.pending).to eq false
        expect(t.transfer).to eq nil
        expect(t.transferCompletionEstimate).to eq nil
      end
    end
  end
end
