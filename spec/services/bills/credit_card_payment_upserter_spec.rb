require 'rails_helper'

RSpec.describe Bills::CreditCardPaymentUpserter do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ea) do
    create(
      :external_account,
      creator: user,
      minimum_payment_amount_in_cents: 3500
    )
  end
  let(:bill) do
    create(:bill, source: ea, creator: user, amount_basis: 'minimum')
  end

  let(:subject) { described_class.new(bill: bill) }

  describe '#new' do
    it 'requires a bill' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#source_in_sync?' do
    it 'returns true if the plaid due date matches our adjusted date' do
      ea.update(next_payment_due_date: Date.current)
      expect(subject).to receive(:adjusted_date).and_return Date.current
      expect(subject.source_in_sync?).to eq true
    end

    it 'returns false if the plaid due date doesnt our adjusted date' do
      ea.update(next_payment_due_date: 15.days.ago.to_date)
      expect(subject).to receive(:adjusted_date).and_return Date.current
      expect(subject.source_in_sync?).to eq false
    end

    it 'returns false if the plaid due date is nil' do
      ea.update(next_payment_due_date: nil)
      expect(subject.source_in_sync?).to eq false
    end
  end

  describe '#adjusted_date' do
    it 'returns the future date if plaid gives it to us' do
      ea.update(next_payment_due_date: 1.week.from_now.to_date)
      expect(subject.adjusted_date).to eq 1.week.from_now.to_date
    end

    it 'returns the modified by 1 month date from the next due date if its in the past' do
      ea.update(next_payment_due_date: 1.day.ago)
      expect(subject.adjusted_date).to eq (1.day.ago + 1.month).to_date
    end

    it 'doesnt return a date if there is no baseline next payment due date' do
      ea.update(next_payment_due_date: nil)
      expect(subject.adjusted_date).to eq nil
    end
  end

  describe '#process' do
    context 'when plaid has given us valid date data' do
      context 'when no existing payment exists for the same date plaid says' do
        let(:d) { 1.week.from_now.to_date }

        before do
          ea.update(next_payment_due_date: d)
          bill.bill_payments.destroy_all
        end

        it 'creates a payment with the expected attributes' do
          expect(bill.bill_payments.find_by(due_date: d)).to eq nil
          subject.process
          expect(bill.reload.bill_payments.find_by(due_date: d)).to_not eq nil
          bp = bill.bill_payments.find_by(due_date: d)
          expect(bp).to have_attributes(
            account: bill.account,
            amount_in_cents: bill.next_credit_card_payment_amount_in_cents
          )
          expect(bp.source_synced_at).to_not eq nil
        end
      end

      context 'when an existing payment doesnt exist within the buffer boundary' do
        let(:d) { 1.week.from_now.to_date }

        before do
          ea.update(next_payment_due_date: 1.month.ago)
          bill
          ea.update(next_payment_due_date: d)
          # bill should now have a payment for a month ago, but not the future date
        end

        it 'creates a payment' do
          expect(bill.bill_payments.find_by(due_date: d)).to eq nil
          subject.process
          expect(bill.reload.bill_payments.find_by(due_date: d)).to_not eq nil
          bp = bill.bill_payments.find_by(due_date: d)
          expect(bp).to have_attributes(
            account: bill.account,
            amount_in_cents: bill.next_credit_card_payment_amount_in_cents
          )
          expect(bp.source_synced_at).to_not eq nil
        end
      end

      context 'when an existing payment does exist within the buffer boundary' do
        let(:d) { 1.week.from_now.to_date }

        before do
          ea.update(next_payment_due_date: d - 2.days)
          bill
          ea.update(next_payment_due_date: d)
          # bill should now have a payment for a month ago, but not the future date
        end

        let(:existing) do
          bill.bill_payments.find_by(due_date: (d - 5.days)..(d + 5.days))
        end

        it 'updates the existing payment' do
          expect(existing.due_date).to eq (d - 2.days)
          existing.update(source_synced_at: nil)
          expect(bill.reload.bill_payments.find_by(due_date: d)).to eq nil
          subject.process
          expect(bill.reload.bill_payments.find_by(due_date: d)).to_not eq nil
          existing.reload
          expect(existing).to have_attributes(
            account: bill.account,
            amount_in_cents: bill.next_credit_card_payment_amount_in_cents
          )
          expect(existing.source_synced_at).to_not eq nil
        end

        context 'all existing payments are canceled by user' do
          before do
            bill.bill_payments.update_all(
              canceler_id: user.id,
              canceler_type: 'User',
              canceled_at: Time.current,
              status: 'canceled'
            )
          end

          it 'does not error' do
            expect { subject.process }.to_not(raise_error)
          end

          it 'creates the next pseudo-payment for the correct date' do
            expect(existing).to have_attributes(due_date: d - 2.days)
            expect(bill.reload.next_outstanding_bill_payment).to be nil

            expect { subject.process }.to change { BillPayment.count }.by(1)

            expect(
              bill.reload.next_outstanding_bill_payment
            ).to have_attributes(due_date: d + 1.month)
          end
        end

        context 'existing payment has been marked paid' do
          let(:existing) do
            bill
              .bill_payments
              .find_by(due_date: (d - 5.days)..(d + 5.days))
              .tap { |bp| bp.mark_skipped(skipped_by: user) }
          end

          it 'does not unskip the bill payment' do
            expect { subject.process }.to_not(
              change { existing.reload.status }.from('skipped')
            )
          end
        end

        context 'existing payment has been marked paid' do
          let(:existing) do
            bill
              .bill_payments
              .find_by(due_date: (d - 5.days)..(d + 5.days))
              .tap do |bp|
                bp.update!(
                  transaction_appeared_at: Time.current,
                  trans: create_list(:tran, 1, bank_timestamp: Time.current),
                  status: 'completed'
                )
              end
          end

          it 'does not updates the existing (uneditable) payment' do
            expect(existing.due_date).to eq (d - 2.days)
            existing.update(source_synced_at: nil)

            expect { subject.process }.to_not(
              change { bill.reload.bill_payments.find_by(due_date: d) }
            )

            expect(existing.reload).to have_attributes(
              due_date: d - 2.days,
              account: bill.account,
              amount_in_cents: bill.next_credit_card_payment_amount_in_cents
            )
            expect(existing.source_synced_at).to eq nil
          end

          it 'creates the next pseudo-payment' do
            expect(existing).to have_attributes(due_date: d - 2.days)
            expect { subject.process }.to change { BillPayment.count }.by(1)
            expect(
              bill.reload.next_outstanding_bill_payment
            ).to have_attributes(due_date: d + 1.month)
          end

          context 'next unpaid psuedo-payment already exists' do
            let(:next_pseudo) do
              create :bill_payment, bill: bill, due_date: d + 1.month + 2.days
            end

            ## @anna this needs fixed - not sure what the test for this should be
            # it 'updates existing pseudopayment' do
            #   expect(existing).to have_attributes(due_date: d - 2.days)
            #   expect(next_pseudo).to have_attributes(
            #     due_date: d + 1.month + 2.days
            #   )
            #   expect(bill.next_outstanding_bill_payment).to eq next_pseudo
            #   expect { subject.process }.to_not change { BillPayment.count }
            #   expect(next_pseudo.reload).to have_attributes(
            #     due_date: d + 1.month
            #   )
            #   expect(
            #     bill.reload.next_outstanding_bill_payment
            #   ).to have_attributes(due_date: d + 1.month)
            # end
          end

          context 'next psuedo-payment already exists and is paid' do
            let(:next_pseudo) do
              create :bill_payment,
                     bill: bill,
                     due_date: d + 1.month + 2.days,
                     transaction_appeared_at: Time.current,
                     trans: create_list(:tran, 1, bank_timestamp: Time.current),
                     status: 'completed'
            end

            it 'creates an additional pseudo-payment' do
              expect(existing).to have_attributes(due_date: d - 2.days)
              expect(next_pseudo).to have_attributes(
                due_date: d + 1.month + 2.days
              )
              expect { subject.process }.to change { BillPayment.count }.by(1)
              expect(
                bill.reload.next_outstanding_bill_payment
              ).to have_attributes(due_date: d + 2.months)
            end
          end

          context 'next psuedo-payment already exists and is canceled by user' do
            let(:next_pseudo) do
              create :bill_payment,
                     bill: bill,
                     due_date: d + 1.month + 2.days,
                     canceler: user,
                     canceled_at: Time.current,
                     status: 'canceled'
            end

            it 'creates an additional pseudo-payment' do
              expect(existing).to have_attributes(due_date: d - 2.days)
              expect(next_pseudo).to have_attributes(
                due_date: d + 1.month + 2.days
              )
              expect { subject.process }.to change { BillPayment.count }.by(1)
              expect(
                bill.reload.next_outstanding_bill_payment
              ).to have_attributes(due_date: d + 2.months)
            end
          end
        end
      end
    end

    context 'when plaid has not given us valid updated date data' do
      context 'when the next payment amount is 0 and next pseudo already exists' do
        let(:ea) do
          create(
            :external_account,
            creator: user,
            next_payment_due_date: 2.days.ago,
            minimum_payment_amount_in_cents: nil
          )
        end
        let(:bill) do
          create(
            :bill,
            :skip_payment_creation,
            source: ea,
            creator: user,
            amount_basis: 'minimum'
          )
        end

        let!(:outstanding_pseudo) do
          create :bill_payment,
                 bill: bill,
                 status: :pending,
                 due_date: 2.days.ago
        end

        it 'dun do nuffin' do
          expect { subject.process }.to_not change { BillPayment.count }
        end
      end

      context 'when previous plaid data was 2 months ago' do
        let(:previous) { 2.days.ago }
        let(:expected_date) { previous + 1.month }

        before do
          ea.update(next_payment_due_date: previous)
          bill.bill_payments.destroy_all
        end

        it 'creates a payment with the expected attributes with our derived due date' do
          ea.update(minimum_payment_amount_in_cents: 98_765)
          expect(bill.bill_payments.find_by(due_date: expected_date)).to eq nil
          subject.process
          bp = bill.bill_payments.find_by(due_date: expected_date)
          expect(bp).to have_attributes(
            account: bill.account,
            amount_in_cents: 98_765
          )
          expect(bp.source_synced_at).to eq nil
        end

        context 'with an existing pseudo payment' do
          let(:existing) { bill.bill_payments.find_by(due_date: expected_date) }

          before do
            ea.update(minimum_payment_amount_in_cents: 98_765)
            bill.create_upcoming_payments
            expect(existing).to_not eq nil
          end

          it 'doesnt overwrite a user set amount if plaid is not in sync' do
            existing.update(amount_in_cents: 123, user_edited_amount: true)
            expect(existing.source_synced_at).to eq nil
            subject.process
            expect(existing.reload.source_synced_at).to eq nil
            expect(existing.amount_in_cents).to eq 123
            expect(bill.next_credit_card_payment_amount_in_cents).to_not eq 123
          end
        end

        context 'then plaid gives us updated data' do
          let(:existing) { bill.bill_payments.find_by(due_date: expected_date) }

          before do
            ea.update(minimum_payment_amount_in_cents: 98_765)
            bill.create_upcoming_payments
            expect(existing).to_not eq nil
          end

          it 'marks the existing as in sync and goes for it.' do
            ea.update(next_payment_due_date: expected_date)
            expect(existing.source_synced_at).to eq nil
            subject.process
            expect(existing.reload.source_synced_at).to_not eq nil
          end

          it 'overwrites the user set amount' do
            existing.update(amount_in_cents: 123, user_edited_amount: true)
            ea.update(next_payment_due_date: expected_date)
            expect(existing.source_synced_at).to eq nil
            subject.process
            expect(existing.reload.source_synced_at).to_not eq nil
            expect(existing.amount_in_cents).to eq bill
                 .next_credit_card_payment_amount_in_cents
          end
        end
      end
    end
  end
end
