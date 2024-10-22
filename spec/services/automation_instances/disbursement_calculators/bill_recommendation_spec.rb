require 'rails_helper'

RSpec.describe AutomationInstances::DisbursementCalculators::BillRecommendation do
  let(:today) { Date.new(2023, 10, 16) } # monday
  let!(:user) { create :user, :with_partner, :with_account }
  let(:source) do
    create :tran,
           name: 'Snazzy Cash Money',
           account:,
           amount_in_cents: 100_00
  end
  let(:account) { user.accounts.first }
  let(:bill) do
    create :bill,
           :manual,
           frequency: bill_frequency,
           day_one: bill_day_one,
           day_two: bill_day_two,
           month_one: bill_month_one,
           month_two: bill_month_two,
           starts_on: today,
           amount_in_cents: 10_00,
           account:
  end
  let(:instance) do
    create :automation_instance,
           :with_automation,
           automation:
             create(
               :automation,
               disbursement_strategy:,
               frequency: automation_frequency,
               day_one: automation_day_one,
               day_two: automation_day_two,
               starts_on: today,
               source:,
               account:
             ),
           account:,
           disbursements: [
             { amount_in_cents: 10_00, target: bill.bill_reserve, priority: 1 }
           ]
  end
  let(:disbursement_strategy) { Automation::USER_DEFINED }
  subject do
    described_class.new(
      bill:,
      automation_instance: instance,
      available_amount:
    )
  end

  before { Timecop.freeze(today) }
  after { Timecop.return }

  describe '#amount_in_cents' do
    let(:available_amount) { 100_00 }

    context 'with no other transfers' do
      context 'with no automations before due date' do
        let(:bill_frequency) { 'weekly' }
        let(:bill_day_one) { Date.new(2023, 10, 16).wday + 1 }
        let(:bill_day_two) { nil }
        let(:bill_month_one) { nil }
        let(:bill_month_two) { nil }
        let(:automation_frequency) { 'monthly' }
        let(:automation_day_one) { 22 }
        let(:automation_day_two) { nil }
        # Next run: Oct 22nd
        #      1 (Oct 16)
        #      x 10_00
        #      -------
        #      10_00

        context 'when the bill has no $ in the reserve' do
          it 'returns the bill amount' do
            expect(subject.amount_in_cents).to eq(10_00)
          end

          context 'the bill has a $0.00 amount' do
            let(:bill) do
              create :bill,
                     :manual,
                     :skip_payment_creation,
                     frequency: bill_frequency,
                     day_one: bill_day_one,
                     day_two: bill_day_two,
                     month_one: bill_month_one,
                     month_two: bill_month_two,
                     starts_on: today,
                     amount_in_cents: 0_00,
                     account:
            end
            let!(:payment) do
              create :bill_payment,
                     bill:,
                     amount_in_cents: 1234,
                     due_date: today
            end
            it 'relies on the bill payment amount' do
              expect(subject.amount_in_cents).to eq(1234)
            end
          end
        end

        context 'when the bill has enough for just the next due date' do
          before { bill.bill_reserve.update(balance_in_cents: 10_00) }
          it 'returns 0' do
            expect(subject.amount_in_cents).to eq(0)
          end
        end
      end

      context 'with only one automation instance until due date' do
        # Next run: Nov 16th
        #       1 (Oct 20)
        # X 10_00
        # -------
        #   10_00
        let(:bill_frequency) { 'monthly' }
        let(:bill_day_one) { 20 }
        let(:bill_day_two) { nil }
        let(:bill_month_one) { nil }
        let(:bill_month_two) { nil }
        let(:automation_frequency) { 'monthly' }
        let(:automation_day_one) { 16 }
        let(:automation_day_two) { nil }

        context 'when the bill has no $ in the reserve' do
          it 'returns the bill amount' do
            expect(subject.amount_in_cents).to eq(10_00)
          end
        end

        context 'when the bill has enough for just the next due date' do
          before { bill.bill_reserve.update(balance_in_cents: 10_00) }
          it 'returns 0' do
            expect(subject.amount_in_cents).to eq(0)
          end

          context 'when the automation trigger is a RecurringTransfer and the bill is due shortly after automation' do
            let(:bill_day_one) { 17 }

            let(:source) do
              create :recurring_transfer,
                     to: account,
                     from: create(:counterparty, :ach, creator: user),
                     amount_in_cents: 10_00,
                     frequency: automation_frequency,
                     day_one: automation_day_one,
                     day_two: automation_day_two,
                     starts_at: today
            end

            it 'returns the bill amount' do
              expect(subject.amount_in_cents).to eq(10_00)
            end
          end
        end

        context 'the next due date is on the next automation run' do
          # Next run: Nov 16th
          #       1 (Nov 16)
          #       2 (Oct 16)
          # X 10_00
          # -------
          #   20_00
          let(:bill_frequency) { 'monthly' }
          let(:bill_day_one) { 16 }
          let(:bill_day_two) { nil }
          let(:bill_month_one) { nil }
          let(:bill_month_two) { nil }
          let(:automation_frequency) { 'monthly' }
          let(:automation_day_one) { 16 }
          let(:automation_day_two) { nil }

          context 'when the bill has no $ in the reserve' do
            it 'returns the bill amount' do
              expect(subject.amount_in_cents).to eq(20_00)
            end
          end

          context 'when the bill has enough for just the next due date' do
            before { bill.bill_reserve.update(balance_in_cents: 10_00) }
            it 'returns enough for the next payment' do
              expect(subject.amount_in_cents).to eq(10_00)
            end
          end

          context 'when the automation trigger is a RecurringTransfer and the bill is due shortly after automation' do
            let(:bill_day_one) { 17 }

            let(:source) do
              create :recurring_transfer,
                     to: account,
                     from: create(:counterparty, :ach, creator: user),
                     amount_in_cents: 10_00,
                     frequency: automation_frequency,
                     day_one: automation_day_one,
                     day_two: automation_day_two,
                     starts_at: today
            end

            context 'when the bill has no $ in the reserve' do
              it 'returns the bill amount * 2' do
                expect(subject.amount_in_cents).to eq(20_00)
              end

              context 'the bill has a $0.00 amount' do
                let(:bill) do
                  create :bill,
                         :manual,
                         :skip_payment_creation,
                         frequency: bill_frequency,
                         day_one: bill_day_one,
                         day_two: bill_day_two,
                         month_one: bill_month_one,
                         month_two: bill_month_two,
                         starts_on: today,
                         amount_in_cents: 0_00,
                         account:
                end
                let!(:payment) do
                  create :bill_payment,
                         bill:,
                         amount_in_cents: 1234,
                         due_date: today
                end
                it 'relies on the bill payment amount' do
                  expect(subject.amount_in_cents).to eq(1234)
                end
              end
            end

            context 'when the bill has enough for just the next due date' do
              before { bill.bill_reserve.update(balance_in_cents: 10_00) }
              it 'returns enough for the next 2 payments' do
                expect(subject.amount_in_cents).to eq(10_00)
              end
            end
          end
        end
      end

      context 'with multiple bills until next automation run' do
        # Next run: Nov 16th
        #       1 (Oct 16)
        #       2 (Oct 23)
        #       3 (Oct 30)
        #       4 (Nov 6)
        #       5 (Nov 13)
        # X 10_00
        # -------
        #   50_00
        let(:bill_frequency) { 'weekly' }
        let(:bill_day_one) { Date.new(2023, 10, 16).wday + 1 }
        let(:bill_day_two) { nil }
        let(:bill_month_one) { nil }
        let(:bill_month_two) { nil }
        let(:automation_frequency) { 'monthly' }
        let(:automation_day_one) { 16 }
        let(:automation_day_two) { nil }
        context 'when the bill has no $ in the reserve' do
          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(50_00)
          end
        end

        context 'when the bill has enough for just the next due date' do
          before { bill.bill_reserve.update(balance_in_cents: 10_00) }
          it 'returns the remaining amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(40_00)
          end
        end

        context 'when the bill is all funded for all payments until the next automation' do
          before { bill.bill_reserve.update(balance_in_cents: 50_00) }
          it 'returns 0' do
            expect(subject.amount_in_cents).to eq(0)
          end
        end

        context 'when the automation trigger is a RecurringTransfer and the bill is due shortly after automation' do
          let(:source) do
            create :recurring_transfer,
                   to: account,
                   from: create(:counterparty, :ach, creator: user),
                   amount_in_cents: 10_00,
                   frequency: automation_frequency,
                   day_one: automation_day_one,
                   day_two: automation_day_two,
                   starts_at: today
          end

          context 'when the bill has no $ in the reserve' do
            it 'returns the amount the bill will need by the next automation date + 2 business days' do
              expect(subject.amount_in_cents).to eq(60_00)
            end

            context 'the bill has a $0.00 amount' do
              let(:bill) do
                create :bill,
                       :manual,
                       :skip_payment_creation,
                       frequency: bill_frequency,
                       day_one: bill_day_one,
                       day_two: bill_day_two,
                       month_one: bill_month_one,
                       month_two: bill_month_two,
                       starts_on: today,
                       amount_in_cents: 0_00,
                       account:
              end
              let!(:payment) do
                create :bill_payment,
                       bill:,
                       amount_in_cents: 1234,
                       due_date: today
              end
              it 'relies on the bill payment amount' do
                expect(subject.amount_in_cents).to eq(1234)
              end
            end
          end

          context 'when the bill has enough for just the next due date' do
            before { bill.bill_reserve.update(balance_in_cents: 10_00) }
            it 'returns the remaining amount the bill will need by the next automation date + 2 business days' do
              expect(subject.amount_in_cents).to eq(50_00)
            end
          end

          context 'when the bill is all funded for all payments until the next automation date + 2 business days' do
            before { bill.bill_reserve.update(balance_in_cents: 50_00) }
            it 'returns 0' do
              expect(subject.amount_in_cents).to eq(10_00)
            end
          end
        end
      end

      context 'with multiple automation runs until next due date' do
        #   10_00 (due Dec 1st)
        # /     2 (Automations on Oct 16th, Nov 16th)
        # -------
        #     500
        let(:bill_frequency) { 'quarterly' }
        let(:bill_day_one) { 1 }
        let(:bill_day_two) { nil }
        let(:bill_month_one) { 12 }
        let(:bill_month_two) { nil }
        let(:automation_frequency) { 'monthly' }
        let(:automation_day_one) { 16 }
        let(:automation_day_two) { nil }

        context 'when the bill has no $ in the reserve' do
          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(500)
          end
        end

        context 'when the bill has some balance, but not enough' do
          before { bill.bill_reserve.update(balance_in_cents: 5_00) }

          it 'returns the remaining amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(2_50)
          end
        end

        context 'when the bill is all funded' do
          before { bill.bill_reserve.update(balance_in_cents: 10_00) }
          it 'returns 0' do
            expect(subject.amount_in_cents).to eq(0)
          end
        end

        context 'when due date overlaps with lunchlady automation run date' do
          let(:bill_frequency) { 'monthly' }
          let(:bill_day_one) { 30 }
          let(:bill_day_two) { nil }
          let(:bill_month_one) { nil }
          let(:bill_month_two) { nil }
          let(:automation_frequency) { 'semi_monthly' }
          let(:automation_day_one) { 20 }
          let(:automation_day_two) { 30 }
          let(:disbursement_strategy) { Automation::LUNCH_LADY }

          #   10_00 (due Oct 30th)
          #   / 1 (Automations on Oct 20th, Oct 30th, but 30th is ignored)
          #   -------
          #   10_00
          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(10_00)
          end
        end

        context 'with other user-defined automations running before due date' do
          #     10_00 (due Dec 1st)
          #       / 2 (Automations on Oct 16th, Nov 16th)
          # ---------
          #       500
          # - 200 / 2 (Other automation on Oct 20th, Nov 20th)
          # ---------
          #       400
          let!(:other_automation) do
            create(
              :automation,
              :user_defined,
              :with_rules,
              disbursements: [
                {
                  amount_in_cents: 1_00,
                  target: bill.bill_reserve,
                  priority: 1
                }
              ],
              frequency: 'monthly',
              day_one: 30,
              day_two: nil,
              starts_on: today,
              account:
            )
          end

          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(400)
          end
        end

        context 'with other lunchlady automations running before due date' do
          # Predicted balance on Dec 1st:
          #         0_00 (No transfers or fixed-amount automations)
          # ------------
          # Obligations:
          #        10_00 (due Dec 1st)
          #        -0_00 (predicted balance on Dec 1st)
          # ------------
          #        10_00
          #          / 4 (Automations on Oct 16th, Oct 20th, Nov 16th, Nov 20th)
          # ------------
          #         2_50

          let!(:other_automation) do
            create(
              :automation,
              :lunchlady,
              :with_rules,
              disbursements: [
                {
                  amount_in_cents: 5_00,
                  target: bill.bill_reserve,
                  priority: 1
                }
              ],
              frequency: 'monthly',
              day_one: 20,
              day_two: nil,
              starts_on: today,
              account:
            )
          end

          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(250)
          end
        end

        context 'with incoming transfers running before due date' do
          # Predicted balance on Dec 1st:
          #         1_00 (One-off transfer on Nov 1st)
          # ------------
          # Obligations:
          #        10_00 (due Dec 1st)
          #        -1_00 (predicted balance on Dec 1st)
          # ------------
          #         9_00
          #          / 2 (Automations on Oct 16th, Nov 16th)
          # ------------
          #         4_50

          let!(:one_off_transfer) do
            create(
              :transfer,
              to: bill.bill_reserve,
              from: account,
              amount_in_cents: 1_00,
              process_on: Date.new(2023, 11, 1)
            )
          end

          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(4_50)
          end
        end

        context 'with recurring incoming transfers running before due date' do
          # Predicted balance on Dec 1st:
          #         0_50
          #          x 7 (Recurring on Oct 18th, Oct 25th, Nov 1st, Nov 8th, Nov 15th, Nov 22nd, Nov 29th)
          # ------------
          #         3_50
          # Obligations:
          #        10_00 (due Dec 1st)
          #        -3_50 (predicted balance on Dec 1st)
          # ------------
          #         6_50
          #          / 2 (Automations on Oct 16th, Nov 16th)
          # ------------
          #         3_25

          let!(:recurring_transfer) do
            create(
              :recurring_transfer,
              to: bill.bill_reserve,
              from: account,
              amount_in_cents: 50,
              frequency: 'weekly',
              day_one: 3, # wednesday
              day_two: nil,
              starts_at: today
            )
          end

          it 'returns the amount the bill will need by the next automation' do
            expect(subject.amount_in_cents).to eq(3_25)
          end
        end
      end
    end
  end
end
