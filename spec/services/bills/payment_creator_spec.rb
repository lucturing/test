require 'rails_helper'

RSpec.describe Bills::PaymentCreator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(
      :bill_counterparty,
      creator: user, account: account, payment_method: 'check'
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

  describe '#process' do
    before { allow(bill).to receive(:create_first_payments).and_return true }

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
  end
end
