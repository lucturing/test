require 'rails_helper'

RSpec.describe RecurringItemStreams::PaycheckQualifiers::Monthly do
  let_it_be(:account) { create(:account) }
  let_it_be(:category) { account.team.categories.find_by(name: 'paycheck') }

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
      occurred_at: '2023-3-31' # would use 4/1 but its a saturday
    )
  end

  let(:subject) { described_class.new(trans: [tx1, tx2]) }

  describe '#qualifies?' do
    context 'with a single transaction' do
      let(:subject) { described_class.new(trans: [tx1]) }

      it 'returns false, cuz not enough info to prove monthly' do
        expect(subject.qualifies?).to eq false
      end
    end

    it 'checks the schedule fit if theres more than 1 transaction' do
      expect(subject).to receive(:fits_date_distance?).and_return true
      expect(subject.qualifies?).to eq true
    end
  end

  describe '#projected_next_day' do
    it 'returns the expected date if any instance happened on the first of the month' do
      Timecop.freeze(Date.parse('2023-04-05')) do
        expect(subject.projected_next_day).to eq Date.new(2023, 5, 1)
      end
    end
  end

  describe '#day_distribution' do
    let!(:tx3) do
      create(
        :tran,
        account: account,
        name: 'Gusto Payroll',
        occurred_at: '2023-05-01'
      )
    end
    let!(:tx4) do
      create(
        :tran,
        account: account,
        name: 'Gusto Payroll',
        occurred_at: '2023-06-01'
      )
    end

    let(:subject) { described_class.new(trans: [tx1, tx2, tx3, tx4]) }

    it 'returns the expected distribution' do
      expect(subject.day_distribution).to eq({ 1 => 3, 31 => 1 })
    end
  end

  describe '#fits_date_distance?' do
    context 'when the payment dates are clean banking days' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-02-01'
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-01'
        )
      end

      it 'returns true' do
        expect(subject.fits_date_distance?).to eq true
      end
    end

    context 'when the payment dates are not entirely on clean banking days' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-03-31'
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          name: 'Gusto Payroll',
          occurred_at: '2023-05-01'
        )
      end

      it 'returns true' do
        expect(subject.fits_date_distance?).to eq true
      end
    end
  end
end
