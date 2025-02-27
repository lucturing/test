require 'rails_helper'

RSpec.describe BillPayments::ProgressCalculator do
  let(:bill_payment) do
    create(:bill_payment,
           :with_bill,
           amount_in_cents: 10_00,
           due_date: tuesday + 1.week)
  end
  let(:bill) { bill_payment.bill }
  let(:bill_reserve) { bill_payment.bill_reserve }
  let(:progress_calculator) { described_class.new(bill_payment.reload) }
  let(:tuesday) { Date.new(2024, 8, 27) }
  let(:account) { bill.account }

  before { Timecop.freeze(tuesday) }
  after { Timecop.return }

  describe '#underfunded?' do
    let(:disbursement) do
      {
        target: bill_payment.bill_reserve,
        amount_in_cents: 500
      }
    end

    let(:automation) do
      create(
        :automation,
        :lunchlady,
        :with_rules,
        account:,
        skip_payday_generation: true,
        disbursements: [disbursement],
        frequency: 'weekly',
        day_one: (tuesday + 1.day).wday + 1
      )
    end

    context 'when lunchlady runs before due date' do
      let!(:automation_instance) do
        create(:automation_instance,
               automation_rule: automation.automation_rules.first,
               process_on: 1.day.from_now,
               automation:)
      end
      it 'returns false' do
        expect(progress_calculator.underfunded?).to be false
      end
    end

    context 'when lunchlady runs on due date' do
      let!(:automation_instance) do
        create(:automation_instance,
               automation_rule: automation.automation_rules.first,
               process_on: bill_payment.due_date,
               automation:)
      end

      it 'returns true' do
        expect(progress_calculator.underfunded?).to be true
      end
    end

    context 'when lunchlady runs after due date' do
      let!(:automation_instance) do
        create(:automation_instance,
               automation_rule: automation.automation_rules.first,
               process_on: bill_payment.due_date + 1.day,
               automation:)
      end

      context 'when preceding payment amount is less than predicted balance at due date' do
        before { bill_reserve.update(balance_in_cents: 500) }

        it 'returns true' do
          expect(progress_calculator.underfunded?).to be true
        end
      end

      context 'when preceding payment amount is equal to predicted balance at due date' do
        before { bill_reserve.update(balance_in_cents: 1000) }

        it 'returns false' do
          expect(progress_calculator.underfunded?).to be false
        end
      end
    end

    context 'when an incoming transfer will be completed before the due date' do
      let!(:transfer) do
        create(:transfer,
               from: bill.account,
               to: bill_reserve,
               amount_in_cents: 10_00,
               process_on: 1.day.from_now)
      end

      it 'returns false' do
        expect(progress_calculator.underfunded?).to be false
      end

      context 'when incoming transfer amount will not cover the bill payment' do
        let!(:transfer) do
          create(:transfer,
                 from: bill.account,
                 to: bill_reserve,
                 amount_in_cents: 5_00,
                 process_on: 1.day.from_now)
        end

        it 'returns true' do
          expect(progress_calculator.underfunded?).to be true
        end
      end

      context 'with both incoming and outgoing transfers, where bill payment will not be covered' do
        let!(:outgoing_transfer) do
          create(:transfer,
                 from: bill_reserve,
                 to: bill.account,
                 amount_in_cents: 5_00,
                 process_on: 1.day.from_now)
        end

        it 'returns true' do
          expect(progress_calculator.underfunded?).to be true
        end
      end

      context 'with both incoming and outgoing transfers, where bill payment will be covered' do
        let!(:transfer) do
          create(:transfer,
                 from: bill.account,
                 to: bill_reserve,
                 amount_in_cents: 20_00,
                 process_on: 1.day.from_now)
        end
        let!(:outgoing_transfer) do
          create(:transfer,
                 from: bill_reserve,
                 to: bill.account,
                 amount_in_cents: 10_00,
                 process_on: 1.day.from_now)
        end

        it 'returns false' do
          expect(progress_calculator.underfunded?).to be false
        end
      end
    end

    context 'when an incoming transfer will be completed after the due date' do
      let!(:transfer) do
        create(:transfer,
               from: bill.account,
               to: bill_reserve,
               amount_in_cents: 10_00,
               process_on: bill_payment.due_date + 1.day)
      end

      it 'returns true' do
        expect(progress_calculator.underfunded?).to be true
      end
    end

    context 'when an incoming transfer will be completed on the due date' do
      let!(:transfer) do
        create(:transfer,
               from: bill.account,
               to: bill_reserve,
               amount_in_cents: 10_00,
               process_on: bill_payment.due_date)
      end

      it 'returns true' do
        expect(progress_calculator.underfunded?).to be true
      end
    end

    context 'when a user-defined automation will be completed before the due date' do
      let!(:automation) do
        create(:automation,
               :user_defined,
               :with_rules,
               account:,
               skip_payday_generation: true,
               disbursements: [disbursement],
               frequency: 'weekly',
               day_one: (tuesday + 1.day).wday + 1)
      end
      let!(:automation_instance) do
        create(:automation_instance,
               automation:,
               automation_rule: automation.automation_rules.first,
               process_on: tuesday + 2.days)
      end

      it 'returns true if the amount will not cover the bill' do
        bill_reserve.update(balance_in_cents: 0)
        expect(progress_calculator.underfunded?).to be true
      end

      context 'when the amount will cover the bill' do
        let(:disbursement) do
          {
            target: bill_payment.bill_reserve,
            amount_in_cents: 10_00
          }
        end

        it 'returns false' do
          expect(progress_calculator.underfunded?).to be false
        end
      end

      context 'when the automation runs multiple times and covers payment' do
        let(:bill_payment) do
          create(:bill_payment,
                 :with_bill,
                 amount_in_cents: 10_00,
                 due_date: tuesday + 2.weeks)
        end

        it 'returns false' do
          expect(progress_calculator.underfunded?).to be false
        end
      end
    end
  end

  describe '#catch_up_amount_in_cents' do
    let(:account) { create(:account) }
    let!(:bill) do
      Timecop.freeze(tuesday) do
        create(
          :bill,
          account:,
          amount_in_cents: 10_00,
          frequency: 'weekly',
          day_one: tuesday.wday + 1,
          reserve_mode: 'manual'
        ).tap do |b|
          b.bill_reserve.update(balance_in_cents:)
        end
      end
    end

    context 'partially funded' do
      let(:balance_in_cents) { 12_00 }
      it 'calculates catchup amount per bill payment' do
        expect(bill.bill_payments.map(&:catch_up_amount_in_cents)).to eq(
          [
            0,
            8_00,
            10_00,
            10_00,
            10_00
          ]
        )
      end
    end

    context 'unfunded' do
      let(:balance_in_cents) { 0 }
      it 'calculates catchup amount per bill payment' do
        expect(bill.bill_payments.map(&:catch_up_amount_in_cents)).to eq(
          [
            10_00,
            10_00,
            10_00,
            10_00,
            10_00
          ]
        )
      end
    end

    context 'overfunded' do
      let(:balance_in_cents) { 60_00 }
      it 'calculates catchup amount per bill payment' do
        expect(bill.bill_payments.map(&:catch_up_amount_in_cents)).to eq(
          [
            0,
            0,
            0,
            0,
            0
          ]
        )
      end
    end
  end
end
