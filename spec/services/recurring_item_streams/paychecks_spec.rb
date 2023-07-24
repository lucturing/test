require 'rails_helper'

RSpec.describe RecurringItemStreams::Paychecks do
  let_it_be(:account) { create(:account) }
  let_it_be(:category) { account.team.categories.find_by(name: 'paycheck') }

  let(:subject) { described_class.new(account: account) }

  describe '#items' do
    context 'with no matchers' do
      it 'returns an empty array' do
        expect(subject.items).to eq []
      end
    end

    context 'it returns an array of objects that match' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          direct_deposit: true,
          amount_in_cents: 50_000,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-01',
          category: category
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          direct_deposit: true,
          amount_in_cents: 100_000,
          name: 'Gusto Payroll',
          occurred_at: '2023-04-01',
          category: category
        )
      end

      it 'returns a paycheck item' do
        Timecop.freeze('2023-04-01') do
          expect(subject.items).to eq(
            [
              OpenStruct.new(
                flow: 'paycheck',
                last_date: tx2.occurred_at.to_date,
                last_amount_in_cents: tx2.amount_in_cents,
                merchant_name: 'Gusto Payroll',
                status: 'ACTIVE',
                first_date: tx1.occurred_at.to_date,
                description: tx2.description,
                category: 'paycheck',
                is_active: true,
                average_amount_in_cents: 75_000,
                transaction_ids: [tx1.id, tx2.id],
                frequency: 'monthly'
              )
            ]
          )
        end
      end
    end
  end

  describe '#decision' do
    let!(:tx1) do
      create(
        :tran,
        account: account,
        direct_deposit: true,
        amount_in_cents: 50_000,
        name: 'Gusto Payroll',
        occurred_at: Date.today.beginning_of_month,
        category: category
      )
    end

    let(:expected) do
      {
        flow: 'paycheck',
        last_date: tx1.occurred_at.to_date,
        last_amount_in_cents: tx1.amount_in_cents,
        merchant_name: 'Gusto Payroll',
        status: 'ACTIVE',
        first_date: tx1.occurred_at.to_date,
        description: tx1.description,
        category: 'paycheck',
        is_active: true,
        average_amount_in_cents: 50_000,
        transaction_ids: [tx1.id]
      }
    end

    context 'for a monthly matcher' do
      it 'returns a paycheck item' do
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Monthly
        ).to receive(:qualifies?).and_return true
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::SemiMonthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::EveryOtherWeek
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Weekly
        ).to receive(:qualifies?).and_return false
        expect(subject.decision([tx1])).to eq(
          [OpenStruct.new(expected.merge(frequency: 'monthly'))]
        )
      end
    end

    context 'for a semi monthly matcher' do
      it 'returns a paycheck item' do
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Monthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::SemiMonthly
        ).to receive(:qualifies?).and_return true
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::EveryOtherWeek
        ).to receive(:qualifies?).and_return true
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Weekly
        ).to receive(:qualifies?).and_return false
        expect(subject.decision([tx1])).to eq(
          [OpenStruct.new(expected.merge(frequency: 'semi_monthly'))]
        )
      end
    end

    context 'for a every other week matcher' do
      it 'returns a paycheck item' do
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Monthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::SemiMonthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::EveryOtherWeek
        ).to receive(:qualifies?).and_return true
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Weekly
        ).to receive(:qualifies?).and_return false
        expect(subject.decision([tx1])).to eq(
          [OpenStruct.new(expected.merge(frequency: 'every_other_week'))]
        )
      end
    end

    context 'for a weekly matcher' do
      it 'returns a paycheck item' do
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Monthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::SemiMonthly
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::EveryOtherWeek
        ).to receive(:qualifies?).and_return false
        expect_any_instance_of(
          RecurringItemStreams::PaycheckQualifiers::Weekly
        ).to receive(:qualifies?).and_return true
        expect(subject.decision([tx1])).to eq(
          [OpenStruct.new(expected.merge(frequency: 'weekly'))]
        )
      end
    end
  end
end
