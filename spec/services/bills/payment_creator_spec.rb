require 'rails_helper'

RSpec.describe Bills::PaymentCreator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(
      :bill_counterparty,
      creator: user, account: account, payment_method: 'check', tp_id: nil
    )
  end
  let(:bill) do
    build(
      :bill,
      creator: user,
      account: account,
      frequency: 'monthly',
      day_one: 5,
      amount_in_cents: 12_345,
      starts_on: Date.today,
      bill_counterparty: bcp
    )
  end

  let(:subject) { described_class.new(bill: bill) }

  describe '#payment_schedule' do
    it 'asks the scheduler what the schedule is' do
      sch = Bills::Schedule.new(bill: bill)
      expect(sch).to receive(:list)
      expect(Bills::Schedule).to receive(:new).with(bill: bill).and_return sch
      subject.payment_schedule
    end
  end

  describe '#process' do
    before { allow(bill).to receive(:create_upcoming_payments).and_return true }

    context 'with a bill source' do
      let(:tx) { create(:tran, account: account) }

      it 'associates the first bill payment with the source transaction if provided' do
        Timecop.freeze(Date.parse('2021-01-04').to_time) do
          bill =
            create(
              :bill,
              creator: user,
              account: account,
              frequency: 'monthly',
              day_one: 5,
              amount_in_cents: 12_345,
              starts_on: Date.today,
              bill_counterparty: bcp,
              source: tx
            )
          bill.bill_payments.destroy_all
          tx.update(occurred_at: Date.parse('2021-01-05'), bill_payment_id: nil)
          expect { described_class.new(bill: bill).process }.to change(
            BillPayment,
            :count
          ).by(1)
          expect(tx.reload.bill_payment).to_not eq nil
          expect(tx.bill_payment.due_date).to eq tx.occurred_at
        end
      end

      it 'creates a new backdated bill payment for the source transaction date if provided' do
        tx.update(occurred_at: 1.week.ago)
        bill =
          create(
            :bill,
            creator: user,
            account: account,
            frequency: 'monthly',
            day_one: 5,
            amount_in_cents: 12_345,
            starts_on: Date.today,
            bill_counterparty: bcp,
            source: tx
          )
        bill.bill_payments.destroy_all
        tx.update(occurred_at: Date.parse('2021-01-05'), bill_payment_id: nil)
        expect { described_class.new(bill: bill).process }.to change(
          BillPayment,
          :count
        ).by(2)
        expect(tx.reload.bill_payment).to_not eq nil
        expect(tx.bill_payment.due_date).to eq tx.occurred_at
      end
    end

    context 'onetime payment' do
      before { bill.update(frequency: 'onetime', day_one: 6, month_one: 2) }

      it 'creates the only payment' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          expect { subject.process }.to change(BillPayment, :count).by(1)
          expect(subject.payments.length).to eq 1
          pmt = subject.payments.first
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-02-06')
          expect(pmt.will_deliver).to eq false
        end
      end
    end

    context 'monthly payment' do
      it 'creates the first payment for a monthly outside the bill reserve range' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          bill.update(starts_on: Date.today)
          expect { subject.process }.to change(BillPayment, :count).by(1)
          expect(subject.payments.length).to eq 1
          pmt = subject.payments.first
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-02-05')
          expect(pmt.will_deliver).to eq false
        end
      end
    end

    context 'weekly payment' do
      before { bill.update(frequency: 'weekly', day_one: 6) } #Friday

      # it 'creates the first two payments for a weekly' do
      #   Timecop.freeze(Date.parse('2021-01-05').to_time) do
      #     bill.update(starts_on: Date.today)
      #     expect { subject.process }.to change(BillPayment, :count).by(2)
      #     pmt = subject.payments.first
      #     expect(pmt.creator).to eq user
      #     expect(pmt.account).to eq account
      #     expect(pmt.bill_counterparty).to eq bcp
      #     expect(pmt.amount_in_cents).to eq 12_345
      #     expect(pmt.due_date).to eq Date.parse('2021-01-08')
      #     expect(pmt.will_deliver).to eq false
      #     pmt = subject.payments.last
      #     expect(pmt.creator).to eq user
      #     expect(pmt.account).to eq account
      #     expect(pmt.bill_counterparty).to eq bcp
      #     expect(pmt.amount_in_cents).to eq 12_345
      #     expect(pmt.due_date).to eq Date.parse('2021-01-15')
      #     expect(pmt.will_deliver).to eq false
      #   end
      # end
    end

    context 'yearly payment' do
      before { bill.update(frequency: 'yearly', day_one: 6, month_one: 1) } #Friday

      # it 'creates the first payment for a yearly' do
      #   Timecop.freeze(Date.parse('2021-01-05').to_time) do
      #     expect { subject.process }.to change(BillPayment, :count).by(1)
      #     pmt = subject.payments.first
      #     expect(pmt.creator).to eq user
      #     expect(pmt.account).to eq account
      #     expect(pmt.bill_counterparty).to eq bcp
      #     expect(pmt.amount_in_cents).to eq 12_345
      #     expect(pmt.due_date).to eq Date.parse('2021-01-06')
      #     expect(pmt.will_deliver).to eq false
      #   end
      # end
    end
  end
end
