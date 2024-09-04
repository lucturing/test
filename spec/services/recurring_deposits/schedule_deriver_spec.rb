require 'rails_helper'

RSpec.describe RecurringDeposits::ScheduleDeriver do
  subject { described_class.new(dates:) }
  describe '#frequency' do
    context 'daily frequency' do
      let(:dates) do
        [
          Time.current,
          1.day.ago,
          2.days.ago,
          3.days.ago,
          5.days.ago,
          6.days.ago
        ]
      end

      it 'returns daily' do
        expect(subject.frequency).to eq 'daily'
      end
    end

    context 'weekly frequency' do
      let(:dates) { [Time.current, 1.week.ago] }

      it 'returns weekly' do
        expect(subject.frequency).to eq 'weekly'
      end
    end

    context 'biweekly frequency' do
      let(:dates) do
        [
          Date.parse('2023-08-07'),
          Date.parse('2023-08-21'),
          Date.parse('2023-09-04')
        ]
      end

      it 'returns every_other_week' do
        expect(subject.frequency).to eq 'every_other_week'
      end
    end

    context 'nonstandard twice-a-month frequency' do
      let(:dates) do
        # See paycheck stream #657
        [
          Date.parse('2023-12-08'),
          Date.parse('2024-01-25'),
          Date.parse('2024-02-09'),
          Date.parse('2024-02-23'),
          Date.parse('2024-03-08'),
          Date.parse('2024-03-23'),
          Date.parse('2024-04-10')
        ]
      end

      it 'returns semi_monthly' do
        expect(subject.frequency).to eq 'semi_monthly'
      end
    end

    context 'twice a month frequency' do
      let(:dates) do
        [
          Date.parse('2023-08-01'),
          Date.parse('2023-08-15'),
          Date.parse('2023-09-01')
        ]
      end

      it 'returns semi_monthly' do
        expect(subject.frequency).to eq 'semi_monthly'
      end
    end

    context 'monthly frequency' do
      let(:dates) { [Time.current, 1.month.ago] }

      it 'returns monthly' do
        expect(subject.frequency).to eq 'monthly'
      end
    end

    context 'quarterly frequency' do
      let(:dates) { [Time.current, 3.months.ago] }

      it 'returns quarterly' do
        expect(subject.frequency).to eq 'quarterly'
      end
    end

    context 'semi_yearly frequency' do
      let(:dates) { [Time.current, 6.months.ago] }

      it 'returns semi_yearly' do
        expect(subject.frequency).to eq 'semi_yearly'
      end
    end

    context 'yearly frequency' do
      let(:dates) { [Time.current, 1.year.ago] }

      it 'returns yearly' do
        expect(subject.frequency).to eq 'yearly'
      end
    end
  end
end
