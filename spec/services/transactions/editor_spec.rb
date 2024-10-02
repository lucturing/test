require 'rails_helper'
include GraphQL::TestHelpers

describe Transactions::Editor do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }

  let_it_be(:new_cat) do
    create(:category, team: account.team, name: 'Bojangles')
  end
  let_it_be(:tx) { create(:tran, account:, amount_in_cents: -1234) }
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

  let(:subject) { described_class.new(tx:, params:, editor: user) }
  let(:yesterday) { 1.day.ago.to_date }

  describe '#process' do
    describe 'editing the transaction name' do
      let(:params) { { name: 'new name' } }

      it 'successfully updates the name when provided' do
        expect { subject.process }.to change { tx.reload.name }.to('new name')
      end

      context 'when nil is provided' do
        let(:params) { { name: nil } }

        it 'doesnt modify the name' do
          expect { subject.process }.to_not(change { tx.reload.name })
        end
      end

      context 'when empty string is provided' do
        let(:params) { { name: '' } }

        it 'doesnt modify the name' do
          expect { subject.process }.to_not(change { tx.reload.name })
        end
      end
    end

    describe 'editing the category' do
      let(:params) { { category_id: new_cat.id } }
      let!(:original_category) { tx.category }

      let_it_be(:rule) do
        Rules::Creator.new(tx:, rule_type: 'category', user:).create
      end

      it 'successfully updates the category when provided' do
        expect { subject.process }.to change { tx.reload.category }.to(new_cat)
      end

      it 'successfully updates the category applied by a rule and clears the rule' do
        tx.update(applied_rule_ids: [rule.id])
        expect { subject.process }.to change {
                                        [tx.reload.category, tx.applied_rules]
                                      }
          .from([original_category, [rule]])
          .to([new_cat, []])
      end

      context 'when nil is provided' do
        let(:params) { { category_id: nil } }

        it 'doesnt modify the category' do
          expect { subject.process }.to_not(change { tx.reload.category })
        end
      end

      context 'when empty string is provided' do
        let(:params) { { category_id: '' } }

        it 'doesnt modify the category' do
          expect { subject.process }.to_not(change { tx.reload.category })
        end
      end
    end

    describe 'engaging with a bill payment' do
      before { tx.update(amount_in_cents: -1234) }
      let(:params) { { bill_payment_id: bp.id } }

      it 'associates the tx to the bill payment' do
        expect(bp.transaction_appeared_at).to eq nil
        expect { subject.process }.to change { tx.reload.bill_payment_id }
          .from(nil)
          .to(bp.id)
        expect(tx.spend_from_editor_id).to eq user.id
        expect(bp.reload.transaction_appeared_at).to be_kind_of(Date)
      end

      context 'if the provided id isnt a bill the account has access to' do
        let(:params) { { bill_payment_id: '123' } }

        it 'populates an error' do
          subject.process
          expect(subject.errors).to eq [
            {
              error: 'That payment could not be found',
              field: 'bill_payment_id'
            }
          ]
        end
      end

      context 'with a flex reserve' do
        let(:params) { { bill_payment_id: bp.id } }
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
          expect { subject.process }.to change { tx.reload.bill_payment_id }
            .from(nil)
            .to(bp.id)
          expect(tx.spend_from_editor_id).to eq user.id
          expect(bp.reload.transaction_appeared_at).to be_kind_of(Date)
        end

        it 'creates appropriate ledger items' do
          expect { subject.process }.to change { reserve.ledger_items.count }
            .from(1)
            .to(2)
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
            expect { subject.process }.to_not(
              change do
                [
                  reserve.ledger_items.count,
                  tx.reload.subaccount_id,
                  tx.bill_payment_id
                ]
              end
            )
          end

          it 'populates errors' do
            subject.process
            expect(subject.errors).to eq [
              {
                error:
                  'Cannot be associated - transaction amount exceeds bill reserve balance',
                field: :tx
              }
            ]
          end
        end
      end

      it 'raises an error if the bill payment is an actually paid bill that isnt associated' do
        bp.update(
          payable: true,
          transfer: create(:transfer, transaction_appeared_at: Time.current)
        )
        subject.process
        expect(subject.errors).to eq [
          {
            field: 'bill_payment_id',
            error:
              'That payment was directly paid and cannot be associated manually'
          }
        ]
        expect(tx.bill_payment_id).to eq nil
      end

      context 'changing from one bill payment to another' do
        it 'makes the correct changes' do
          bp.update(due_date: 1.month.ago)
          bill.create_upcoming_payments
          bp2 = bill.bill_payments.order(:due_date).last
          expect(bp2.id).to_not eq bp.id
          tx.update(bill_payment_id: bp.id)
          expect(bp.reload.trans.count).to eq 1
          editor =
            described_class.new(
              tx:,
              params: {
                bill_payment_id: bp2.id
              },
              editor: user
            )
          editor.process
          expect(tx.reload.bill_payment_id).to eq bp2.id
          expect(tx.spend_from_editor_id).to eq user.id
          expect(bp.reload.trans.count).to eq 0
        end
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
        editor =
          described_class.new(
            tx:,
            params: {
              bill_payment_id: bp2.id
            },
            editor: user
          )
        editor.process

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

        editor =
          described_class.new(
            tx:,
            params: {
              bill_payment_id: bp2.id
            },
            editor: user
          )
        editor.process

        expect(tx.reload.bill_payment_id).to eq bp2.id
        expect(bp.reload.trans.count).to eq 0
        expect(tx.applied_rule_ids).to eq [rule.id]
      end

      it 'disassociates the bill payment if clear_bill_payment is specified' do
        tx.update(bill_payment_id: bp.id)
        bp.update(transaction_appeared_at: 1.day.ago)
        expect(bp.reload.status).to eq 'completed'
        editor =
          described_class.new(
            tx:,
            params: {
              bill_payment_id: nil,
              clear_bill_payment: true
            },
            editor: user
          )
        editor.process
        expect(editor.errors).to eq []
        expect(tx.reload.bill_payment_id).to eq nil
        expect(tx.spend_from_editor_id).to eq user.id
        expect(bp.reload.transaction_appeared_at).to eq nil
        expect(bp.status).to eq 'processed'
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
          bp.update(transaction_appeared_at: yesterday)

          expect do
            editor =
              described_class.new(
                tx:,
                params: {
                  bill_payment_id: nil,
                  clear_bill_payment: true
                },
                editor: user
              )
            editor.process
            expect(editor.errors).to eq []
          end.to change {
                   [
                     bp.reload.status,
                     bp.transaction_appeared_at,
                     tx.reload.subaccount_id,
                     tx.bill_payment_id,
                     tx.spend_from_editor_id
                   ]
                 }
            .from(['completed', yesterday, reserve.id, bp.id, nil])
            .to(['processed', nil, nil, nil, user.id])
        end

        it 'disassociates the bill payment if specified (by a rule) and clears the rule' do
          tx.update(bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: 1.day.ago)
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])

          expect do
            editor =
              described_class.new(
                tx:,
                params: {
                  bill_payment_id: nil,
                  clear_bill_payment: true
                },
                editor: user
              )
            editor.process
            expect(editor.errors).to eq []
          end.to change {
                   [
                     bp.reload.status,
                     bp.transaction_appeared_at,
                     tx.reload.subaccount_id,
                     tx.bill_payment_id,
                     tx.spend_from_editor_id,
                     tx.applied_rule_ids
                   ]
                 }
            .from(['completed', yesterday, reserve.id, bp.id, nil, [rule.id]])
            .to(['processed', nil, nil, nil, user.id, []])
        end

        it 'doesnt disassociate a bill payment thats an actual payment transaction' do
          tx.update(bill_payment_id: bp.id)
          bp.update(
            transaction_appeared_at: 1.day.ago,
            transfer: create(:transfer, transaction_appeared_at: 1.day.ago)
          )
          editor =
            described_class.new(
              tx:,
              params: {
                bill_payment_id: nil,
                clear_bill_payment: true
              },
              editor: user
            )
          editor.process
          expect(editor.errors).to eq [
            {
              field: 'bill_payment_id',
              error:
                'This transaction cannot be unassociated from a directly paid bill payment.'
            }
          ]
          expect(tx.reload.bill_payment_id).to eq bp.id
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
      let(:params) { { subaccount_id: goal.id } }
      before { tx.update(amount_in_cents: -500) }

      it 'runs the goal adjuster apply if associating to a valid goal' do
        ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
        expect(ga).to receive(:apply).and_call_original
        expect(Transactions::SubaccountAdjuster).to receive(:new).with(
          tx:,
          subaccount: goal
        ).and_return ga

        expect { subject.process }.to change {
                                        [tx.reload.goal_id,
                                         tx.spend_from_editor_id]
                                      }
          .from([nil, nil])
          .to([goal.id, user.id])
      end

      it 'returns an error if the goal doesnt belong to the users the account is associated with' do
        goal.update(account: create(:account))
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        expect { subject.process }.to_not(
          change { tx.reload.subaccount_id }.from(nil)
        )

        expect(subject.errors).to eq [
          {
            field: 'subaccount_id',
            error: 'That subaccount could not be found'
          }
        ]
      end

      it 'returns an error if the transaction is a credit' do
        tx.update(amount_in_cents: 500)
        expect(Transactions::SubaccountAdjuster).to_not receive(:new)
        expect { subject.process }.to_not(change { tx.reload.subaccount_id })

        expect(subject.errors).to eq [
          {
            field: 'id',
            error:
              "Credit transactions can't be applied directly to a goal. Please transfer funds instead."
          }
        ]
      end

      context 'clearing a goal' do
        let(:params) { { clear_subaccount: true } }

        it 'unassociates a transaction with a goal' do
          tx.update(goal_id: goal.id)
          ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
          expect(ga).to receive(:revert).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: goal
          ).and_return ga
          expect { subject.process }.to change { tx.reload.goal_id }
            .from(goal.id)
            .to(nil)
        end

        it 'disassociates the goal if specified (by a rule) and clears the rule' do
          tx.update(goal_id: goal.id)
          rule =
            Rules::Creator.new(
              tx:,
              rule_type: 'spend_from_subaccount',
              user:
            ).create
          tx.update(applied_rule_ids: [rule.id])
          ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
          expect(ga).to receive(:revert).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: goal
          ).and_return ga

          expect { subject.process }.to change {
                                          [tx.reload.goal_id,
                                           tx.applied_rule_ids, tx.spend_from_editor_id]
                                        }
            .from([goal.id, [rule.id], nil])
            .to([nil, [], user.id])
        end
      end

      context 'swap from a goal to a payment' do
        let(:params) { { bill_payment_id: bp.id } }

        before do
          tx.update(goal_id: goal.id)

          ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
          expect(ga).to receive(:revert).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: goal
          ).and_return ga
        end

        it 'performs the expected actions' do
          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([goal.id, nil, nil])
            .to([nil, bp.id, user.id])

          expect(subject.errors).to eq []
        end

        it 'will swap from a goal a rule applied to a payment and clear the rule' do
          rule =
            Rules::Creator.new(
              tx:,
              rule_type: 'spend_from_subaccount',
              user:
            ).create
          tx.update(applied_rule_ids: [rule.id])

          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.applied_rule_ids,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([goal.id, [rule.id], nil, nil])
            .to([nil, [], bp.id, user.id])

          expect(subject.errors).to eq []
        end
      end

      context 'swap from a goal to a payment' do
        let(:params) { { subaccount_id: goal.id } }

        before do
          tx.update(bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: Time.current)
          ga = Transactions::SubaccountAdjuster.new(tx:, subaccount: goal)
          expect(ga).to receive(:apply).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: goal
          ).and_return ga
        end

        it 'performs the expected actions' do
          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([nil, bp.id, nil])
            .to([goal.id, nil, user.id])

          expect(subject.errors).to eq []
        end

        it 'will swap from a payment a rule applied to a goal' do
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])

          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.applied_rule_ids,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([nil, [rule.id], bp.id, nil])
            .to([goal.id, [], nil, user.id])

          expect(subject.errors).to eq []
        end
      end

      context 'swap tx from a goal thats from a transfer' do
        let(:params) { { clear_subaccount: true } }

        it 'doesnt unassociate a transaction' do
          tx.update(goal_id: goal.id, transfer_id: 123)
          expect(Transactions::SubaccountAdjuster).to_not receive(:new)
          expect { subject.process }.to_not(change { [tx.reload.goal_id] })

          expect(subject.errors).to eq [
            {
              field: 'subaccount_id',
              error:
                "You can't unassociate from that goal. This transaction is from a transfer to that goal."
            }
          ]
        end
      end
    end

    describe 'engaging with a bill reserve' do
      let(:params) { { subaccount_id: bill_reserve.id } }
      let_it_be(:original_tran) do
        create(:tran, account:, amount_in_cents: 100_00)
      end
      let_it_be(:bill_reserve) do
        create(:bill_reserve, account:, creator: user).tap do |g|
          g.ledger_items.create!(
            source: tx,
            credit_amount_in_cents: 100_00,
            ending_balance_in_cents: 100_00
          )
        end
      end
      before { tx.update(amount_in_cents: -500) }

      context 'if associating to a valid bill reserve' do
        let(:adjuster) do
          Transactions::SubaccountAdjuster.new(tx:, subaccount: bill_reserve)
        end

        it 'runs the subaccount adjuster apply' do
          expect(adjuster).to receive(:apply).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: bill_reserve
          ).and_return adjuster

          expect { subject.process }.to(
            change { [tx.reload.subaccount_id, tx.spend_from_editor_id] }
              .from([nil, nil])
              .to([bill_reserve.id, user.id])
          )
        end
      end

      context 'associating with an already-tagged bill payment' do
        let(:params) { { bill_payment_id: bp.id } }
        let!(:existing_tagged_tx) do
          create(
            :tran,
            account:,
            bill_payment: bp,
            amount_in_cents: -0_21
          )
        end
        before { bp.update(transaction_appeared_at: 2.days.ago) }

        context 'flex bill payment' do
          let_it_be(:bill) do
            create(
              :bill,
              :manual,
              bill_reserve:,
              frequency: 'monthly',
              day_one: 1,
              account:,
              starts_on: 1.month.ago
            )
          end

          it 'does not disassociate existing bill payment(s)',
             :aggregate_failures do
            expect { subject.process }.to change { bp.reload.trans.pluck(:id) }
              .from([existing_tagged_tx.id])
              .to([existing_tagged_tx.id, tx.id])
            expect(subject.errors).to be_empty
          end

          it 'does not overwrite transaction_appeared_at' do
            expect { subject.process }.to_not(
              change { bp.reload.transaction_appeared_at }
            )
          end
        end

        context 'smart bill payment' do
          it 'returns an error', :aggregate_failures do
            expect { subject.process }.to_not(
              change { bp.reload.trans.pluck(:id) }.from(
                [existing_tagged_tx.id]
              )
            )
            expect(subject.errors).to_not be_empty
          end
        end

        context 'changing from a bill payment tagged to multiple txes' do
          let(:params) { { clear_bill_payment: true } }

          before { tx.update(bill_payment_id: bp.id) }

          it 'clears bill payment ID' do
            expect { subject.process }.to(
              change { [bp.reload.tran_ids, tx.reload.bill_payment_id] }
                .from([[existing_tagged_tx.id, tx.id], bp.id])
                .to([[existing_tagged_tx.id], nil])
            )
          end

          it "does not change bill payment's status" do
            expect { subject.process }.to_not(
              change { bp.reload.status }.from(BillPayment::COMPLETED_STATUS)
            )
          end

          context 'all txes are untagged from bill payment' do
            it 'marks the bill payment as unpaid' do
              described_class.new(
                tx: existing_tagged_tx,
                params: {
                  clear_bill_payment: true
                },
                editor: user
              ).process

              expect { subject.process }.to(
                change do
                  [bp.reload.status, bp.tran_ids, bp.transaction_appeared_at?]
                end
                  .from([BillPayment::COMPLETED_STATUS, [tx.id], true])
                  .to([BillPayment::PROCESSED_STATUS, [], false])
              )
            end
          end
        end
      end

      context 'if the reserve doesnt belong to the users the account is associated with' do
        before { bill_reserve.update(account: create(:account)) }

        it 'returns an error' do
          expect(Transactions::SubaccountAdjuster).to_not receive(:new)

          expect { subject.process }.to_not(change { tx.reload.subaccount_id })

          expect(subject.errors).to eq [
            {
              field: 'subaccount_id',
              error: 'That subaccount could not be found'
            }
          ]
        end
      end

      context 'if the transaction is a credit' do
        before { tx.update(amount_in_cents: 500) }

        it 'returns an error' do
          expect(Transactions::SubaccountAdjuster).to_not receive(:new)
          expect { subject.process }.to_not(change { tx.reload.subaccount_id })

          expect(subject.errors).to eq [
            {
              field: 'id',
              error:
                "Credit transactions can't be applied directly to a bill reserve. Please transfer funds instead."
            }
          ]
        end
      end

      context 'unassociating a transaction' do
        let(:params) { { clear_subaccount: true } }

        before do
          tx.update(subaccount_id: bill_reserve.id)
          ga =
            Transactions::SubaccountAdjuster.new(
              tx:,
              subaccount: bill_reserve
            )
          expect(ga).to receive(:revert).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: bill_reserve
          ).and_return ga
        end

        it 'breaks the link with the bill reserve' do
          expect { subject.process }.to change {
                                          [tx.reload.subaccount_id,
                                           tx.spend_from_editor_id]
                                        }
            .from([bill_reserve.id, nil])
            .to([nil, user.id])
        end

        it 'disassociates the bill reserve if specified (by a rule) and clears the rule' do
          rule =
            Rules::Creator.new(
              tx:,
              rule_type: 'spend_from_subaccount',
              user:
            ).create

          tx.update(applied_rule_ids: [rule.id])
          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.applied_rule_ids,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([bill_reserve.id, [rule.id], nil])
            .to([nil, [], user.id])
        end
      end

      context 'swapping from a bill_reserve to a payment' do
        let(:params) { { bill_payment_id: bp.id } }

        before do
          tx.update(subaccount: bill_reserve)
          ga =
            Transactions::SubaccountAdjuster.new(
              tx:,
              subaccount: bill_reserve
            )
          expect(ga).to receive(:revert).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: bill_reserve
          ).and_return ga
        end

        it 'will make the swap correctly' do
          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([bill_reserve.id, nil, nil])
            .to([nil, bp.id, user.id])

          expect(subject.errors).to eq []
        end

        it 'will swap from a bill_reserve a rule applied to a payment and clear the rule' do
          rule =
            Rules::Creator.new(
              tx:,
              rule_type: 'spend_from_subaccount',
              user:
            ).create

          tx.update(applied_rule_ids: [rule.id])

          expect { subject.process }.to change {
                                          [
                                            tx.reload.subaccount_id,
                                            tx.applied_rule_ids,
                                            tx.bill_payment_id,
                                            tx.spend_from_editor_id
                                          ]
                                        }
            .from([bill_reserve.id, [rule.id], nil, nil])
            .to([nil, [], bp.id, user.id])

          expect(subject.errors).to eq []
        end
      end

      context 'swapping from a payment to a bill_reserve' do
        let(:params) { { subaccount_id: bill_reserve.id } }
        before do
          tx.update(bill_payment_id: bp.id)
          bp.update(transaction_appeared_at: Time.current)
          ga =
            Transactions::SubaccountAdjuster.new(
              tx:,
              subaccount: bill_reserve
            )
          expect(ga).to receive(:apply).and_call_original
          expect(Transactions::SubaccountAdjuster).to receive(:new).with(
            tx:,
            subaccount: bill_reserve
          ).and_return ga
        end

        it 'will make the swap correctly' do
          expect { subject.process }.to(
            change do
              [
                tx.reload.subaccount_id,
                tx.spend_from_editor_id,
                tx.bill_payment_id,
                bp.reload.transaction_appeared_at
              ]
            end
              .from([nil, nil, bp.id, a_kind_of(Date)])
              .to([bill_reserve.id, user.id, nil, nil])
          )

          expect(subject.errors).to eq []
        end

        it 'will swap from a payment a rule applied to a bill_reserve' do
          rule =
            Rules::Creator.new(tx:, rule_type: 'spend_from_bill', user:)
                          .create
          tx.update(applied_rule_ids: [rule.id])

          expect { subject.process }.to(
            change do
              [
                tx.reload.subaccount_id,
                tx.applied_rule_ids,
                tx.spend_from_editor_id,
                tx.bill_payment_id,
                bp.reload.transaction_appeared_at
              ]
            end
              .from([nil, [rule.id], nil, bp.id, a_kind_of(Date)])
              .to([bill_reserve.id, [], user.id, nil, nil])
          )

          expect(subject.errors).to eq []
        end
      end

      context 'when the transaction is from a transfer' do
        let(:params) { { clear_subaccount: true } }

        before { tx.update(subaccount_id: bill_reserve.id, transfer_id: 123) }
        it 'doesnt unassociate it from the bill_reserve' do
          expect(Transactions::SubaccountAdjuster).to_not receive(:new)

          expect { subject.process }.to_not(
            change { tx.reload.subaccount_id }.from(bill_reserve.id)
          )
          expect(subject.errors).to eq [
            {
              field: 'subaccount_id',
              error:
                "You can't unassociate from that bill reserve. This transaction is from a transfer to that bill reserve."
            }
          ]
        end
      end
    end
  end
end
