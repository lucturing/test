require 'rails_helper'

RSpec.describe RecurringItemStreams::PaycheckQualifiers::SemiMonthly do
  let_it_be(:account) { create(:account) }
  let_it_be(:category) { account.team.categories.find_by(name: 'paycheck') }

  let!(:tx1) do
    create(
      :tran,
      account: account,
      name: 'Gusto Payroll',
      occurred_at: '2023-03-31' # would use 4/1 but its a saturday
    )
  end
  let!(:tx2) do
    create(
      :tran,
      account: account,
      name: 'Gusto Payroll',
      occurred_at: '2023-04-14' # would use 15 but its a saturday
    )
  end

  let(:subject) { described_class.new(trans: [tx1, tx2]) }

  describe '#qualifies?' do
    context 'with a single transaction that falls on a normal day' do
      let(:subject) { described_class.new(trans: [tx1]) }

      it 'returns true for the last day of the month' do
        expect(subject.qualifies?).to eq true
      end

      it 'returns true for the 14th of the month where 15th was a non-banking day' do
        tx1.update(occurred_at: '2023-04-14')
        expect(subject.qualifies?).to eq true
      end

      it 'returns false when the 14th is not an expected semi monthly in the month' do
        tx1.update(occurred_at: '2023-03-14')
        expect(subject.qualifies?).to eq false
      end
    end

    it 'checks the schedule fit if theres more than 1 transaction' do
      expect(subject).to receive(:fits_schedule?).and_return true
      expect(subject.qualifies?).to eq true
    end
  end

  describe '#eligible_payroll_dates_for_set' do
    it 'returns the expected dates' do
      expect(subject.eligible_payroll_dates_for_set).to eq [
           Date.new(2023, 3, 1),
           Date.new(2023, 3, 15),
           Date.new(2023, 3, 16),
           Date.new(2023, 3, 31),
           Date.new(2023, 4, 14),
           Date.new(2023, 4, 28)
         ]
    end
  end

  describe '#projected_next_day' do
    it 'returns the expected date' do
      Timecop.freeze(Date.new(2023, 4, 18)) do
        expect(subject.projected_next_day).to eq Date.new(2023, 4, 28)
      end
    end

    it 'returns the expected date for a start + mid month' do
      tx1.update(occurred_at: '2023-03-01')
      tx2.update(occurred_at: '2023-03-15')
      Timecop.freeze(Date.new(2023, 3, 18)) do
        expect(subject.projected_next_day).to eq Date.new(2023, 3, 31)
      end
    end

    it 'returns the expected date for a mid + end month' do
      tx1.update(occurred_at: '2023-03-15')
      tx2.update(occurred_at: '2023-03-31')
      Timecop.freeze(Date.new(2023, 4, 1)) do
        expect(subject.projected_next_day).to eq Date.new(2023, 4, 14) # adjusted from 4/15
      end
    end

    it 'returns the expected date for a alt mid + end month' do
      tx1.update(occurred_at: '2023-03-16')
      tx2.update(occurred_at: '2023-03-31')
      Timecop.freeze(Date.new(2023, 4, 1)) do
        expect(subject.projected_next_day).to eq Date.new(2023, 4, 14) # adjusted from 4/15
      end
    end
  end

  describe '#fits_schedule?' do
    context 'when the payment dates fall on a weekend' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-31' # would use 4/1 but its a saturday
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-04-14' # would use 15 but its a saturday
        )
      end

      it 'returns a paycheck item' do
        expect(subject.fits_schedule?).to eq true
      end
    end

    context 'when the payment dates fall on banking days for 1 and 15' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-01'
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-15'
        )
      end

      it 'returns a paycheck item' do
        expect(subject.fits_schedule?).to eq true
      end
    end

    context 'when the payment dates fall on banking days for 15 and end of month' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-15'
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-31'
        )
      end

      it 'returns a paycheck item' do
        expect(subject.fits_schedule?).to eq true
      end
    end
  end
end
