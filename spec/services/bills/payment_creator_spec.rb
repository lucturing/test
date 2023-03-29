require 'rails_helper'

RSpec.describe Bills::PaymentCreator do
  let(:date) { Date.parse('01-01-2021') }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:bill) do
    build(
      :bill,
      creator: user,
      account: account,
      frequency: 'monthly',
      day_one: 5,
      starts_on: date,
      amount_in_cents: 12_345,
      autopay: false
    )
  end

  let(:subject) { described_class.new(bill: bill) }

  describe '#process' do
    before do
      allow_any_instance_of(Account).to receive(:available_balance).and_return(
        1234_56
      )
      allow(bill).to receive(:create_upcoming_payments).and_return true
    end

    context 'with a bill source' do
      let(:tx) { create(:tran, account: account) }

      it 'associates the first bill payment with the source transaction if provided' do
        Timecop.freeze(Date.parse('2021-01-04').to_time) do
          bill =
            create(
              :bill,
              :skip_payment_creation,
              creator: user,
              account: account,
              frequency: 'monthly',
              day_one: 5,
              amount_in_cents: 12_345,
              source: tx
            )

          tx.update(occurred_at: Date.parse('2021-01-05'), bill_payment_id: nil)
          expect { described_class.new(bill: bill).process }.to change(
            BillPayment,
            :count
          ).by(1)
          expect(tx.reload.bill_payment).to_not eq nil
          expect(tx.bill_payment.due_date).to eq tx.occurred_at
          expect(tx.bill_payment.transaction_appeared_at).to eq tx.occurred_at
               .to_date
          expect(tx.bill_payment.status).to eq BillPayment.statuses[:completed]
        end
      end

      it 'creates a new backdated bill payment for the source transaction date if provided' do
        tx.update(occurred_at: 1.week.ago)
        bill =
          create(
            :bill,
            :skip_payment_creation,
            creator: user,
            account: account,
            frequency: 'monthly',
            day_one: 5,
            amount_in_cents: 12_345,
            starts_on: date,
            source: tx
          )

        tx.update(occurred_at: Date.parse('2021-01-05'), bill_payment_id: nil)
        expect { described_class.new(bill: bill).process }.to change(
          BillPayment,
          :count
        ).by(2)
        expect(tx.reload.bill_payment).to_not eq nil
        expect(tx.bill_payment.due_date).to eq tx.occurred_at
      end

      context 'autopayable bill' do
        let(:bill) do
          create(
            :bill,
            :autopay,
            creator: user,
            account: account,
            frequency: 'monthly',
            day_one: 5,
            amount_in_cents: 123_45,
            starts_on: date
          )
        end

        it 'reissues new payable payments' do
          Timecop.freeze(date) do
            expect { described_class.new(bill: bill).process }.to(
              change { bill.reload.bill_payments.count }.by(1)
            )
            expect(bill.bill_payments.first).to have_attributes(payable: true)
          end
        end

        it 'processes these payments' do
          Timecop.freeze(date) do
            expect { described_class.new(bill: bill).process }.to(
              change { Transfer.count }.by(1)
            )
          end
        end
      end
    end

    context 'monthly payment' do
      let!(:bill) do
        create(
          :bill,
          :skip_payment_creation,
          creator: user,
          account: account,
          frequency: 'monthly',
          day_one: 5,
          starts_on: Date.parse('2021-01-05'),
          amount_in_cents: 12_345,
          autopay: false
        )
      end

      it 'creates the first payment for a monthly outside the bill reserve range' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          bill.update(starts_on: date)
          expect { subject.process }.to change(BillPayment, :count).by(1)
          expect(subject.payments.length).to eq 1
          pmt = subject.payments.first
          expect(pmt.account).to eq account
          expect(pmt.amount_in_cents).to eq 123_45
          expect(pmt.due_date).to eq Date.parse('2021-01-05')
        end
      end
    end

    context 'monthly when bill is set to autopay' do
      let!(:bill) do
        create(
          :bill,
          :autopay,
          :skip_payment_creation,
          creator: user,
          account: account,
          frequency: 'monthly',
          day_one: 5,
          starts_on: Date.parse('2021-01-05'),
          amount_in_cents: 12_345
        )
      end

      it 'creates the first payment for a monthly outside the bill reserve range' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          expect { subject.process }.to change(BillPayment, :count).by(1)
          expect(subject.payments.length).to eq 1
          pmt = subject.payments.first
          expect(pmt.account).to eq account
          expect(pmt.amount_in_cents).to eq 123_45
          expect(pmt.due_date).to eq Date.parse('2021-01-05')
        end
      end
    end

    context 'weekly payment' do
      before { bill.update(frequency: 'weekly', day_one: 6) } #Friday

      it 'creates the first two payments for a weekly' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          bill.update(starts_on: date)
          expect { subject.process }.to change(BillPayment, :count).by(2)
          pmt = subject.payments.first
          expect(pmt.account).to eq account
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-01-08')
          pmt = subject.payments.last
          expect(pmt.account).to eq account
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-01-15')
        end
      end
    end

    context 'yearly payment' do
      before { bill.update(frequency: 'yearly', day_one: 6, month_one: 1) } #Friday

      it 'creates the first payment for a yearly' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          expect { subject.process }.to change(BillPayment, :count).by(1)
          pmt = subject.payments.first
          expect(pmt.account).to eq account
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-01-06')
        end
      end
    end
  end
end
