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

  describe '#bill_reserve_window_end' do
    it 'returns the expected date for a 14 day window' do
      Timecop.freeze(Date.parse('2021-01-05').to_time) do
        expect(subject.bill_reserve_window_end).to eq Date.parse('2021-01-19')
      end
    end

    it 'returns the expected date for a 30 day window' do
      account.update(bill_reserve_window_days: 30)
      Timecop.freeze(Date.parse('2021-01-05').to_time) do
        expect(subject.bill_reserve_window_end).to eq Date.parse('2021-02-04')
      end
    end
  end

  describe '#process' do
    before { allow(bill).to receive(:create_upcoming_payments).and_return true }

    context 'monthly payment' do
      it 'creates the first payment for a monthly outside the bill reserve range' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          expect { subject.process }.to change(BillPayment, :count).by(1)
          expect(subject.payments.length).to eq 1
          pmt = subject.payments.first
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-02-05')
        end
      end
    end

    context 'weekly payment' do
      before { bill.update(frequency: 'weekly', day_one: 6) } #Friday

      it 'creates the first two payments for a weekly' do
        Timecop.freeze(Date.parse('2021-01-05').to_time) do
          expect { subject.process }.to change(BillPayment, :count).by(2)
          pmt = subject.payments.first
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-01-08')
          pmt = subject.payments.last
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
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
          expect(pmt.creator).to eq user
          expect(pmt.account).to eq account
          expect(pmt.bill_counterparty).to eq bcp
          expect(pmt.amount_in_cents).to eq 12_345
          expect(pmt.due_date).to eq Date.parse('2021-01-06')
        end
      end
    end
  end
end
