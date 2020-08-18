# == Schema Information
#
# Table name: kpi_records
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  range_start :datetime         not null
#  range_type  :string           not null
#  scope       :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_kpi_records_on_range_start_and_scope_and_range_type  (range_start,scope,range_type) UNIQUE
#  index_kpi_records_on_scope                                 (scope)
#
require 'rails_helper'

RSpec.describe KpiRecord, type: :model do
  let(:subject) do
    described_class.new(
      range_type: 'day', range_start: Date.today.beginning_of_day
    )
  end
  describe 'RANGE_TYPES' do
    it 'returns the expected value' do
      expect(KpiRecord::RANGE_TYPES).to eq %w[month day]
    end
  end

  describe 'TZ_CODE' do
    it 'returns the expected value' do
      expect(KpiRecord::TZ_CODE).to eq 'Pacific Time (US & Canada)'
    end

    it 'is a valid timezone' do
      expect { Time.now.in_time_zone(KpiRecord::TZ_CODE) }.to_not raise_error
    end
  end
  describe '.create_or_update_for' do
    it 'expects arguments' do
      expect {
        described_class.create_or_update_for
      }.to raise_error ArgumentError
      expect {
        described_class.create_or_update_for(date: Date.today)
      }.to raise_error ArgumentError
      expect {
        described_class.create_or_update_for(
          date: Date.today, range_type: 'month'
        )
      }.to_not raise_error
      expect {
        described_class.create_or_update_for(
          date: Date.today, range_type: 'month', scope: 'cohort'
        )
      }.to_not raise_error
    end

    context 'for a day range' do
      it 'creates a new record with the expected attributes' do
        expect {
          described_class.create_or_update_for(
            date: Date.today, range_type: 'day'
          )
        }.to change(KpiRecord, :count).by(1)
        kpi = KpiRecord.last
        expect(kpi.data.values).to_not be_empty
        expect(kpi.range_type).to eq 'day'
        expect(kpi.range_start).to eq DateTime.parse(
             "#{Date.today.year}-#{Date.today.month}-#{
               Date.today.day
             } 00:00:00 Pacific Time (US & Canada)"
           )
      end

      it 'doesnt create a new record if there is one existing' do
        described_class.create_or_update_for(
          date: Date.today, range_type: 'day'
        )
        expect {
          described_class.create_or_update_for(
            date: Date.today, range_type: 'day'
          )
        }.to_not change(KpiRecord, :count)
      end

      it 'updates the existing record data' do
        record =
          described_class.create_or_update_for(
            date: Date.today, range_type: 'day'
          )
        expect(record).to receive(:update_data)
        expect(KpiRecord).to receive(:find_by).and_return record
        described_class.create_or_update_for(
          date: Date.today, range_type: 'day'
        )
      end
    end

    context 'for a month range' do
      it 'creates a new record with the expected attributes' do
        expect {
          described_class.create_or_update_for(
            date: Date.today, range_type: 'month'
          )
        }.to change(KpiRecord, :count).by(1)
        kpi = KpiRecord.last
        expect(kpi.data.values).to_not be_empty
        expect(kpi.range_type).to eq 'month'
        d = Date.today.beginning_of_month
        expect(kpi.range_start).to eq DateTime.parse(
             "#{d.year}-#{d.month}-#{d.day} 00:00:00 Pacific Time (US & Canada)"
           )
      end

      it 'doesnt create a new record if there is one existing' do
        described_class.create_or_update_for(
          date: Date.today, range_type: 'month'
        )
        expect {
          described_class.create_or_update_for(
            date: Date.today, range_type: 'month'
          )
        }.to_not change(KpiRecord, :count)
      end

      it 'updates the existing record data' do
        record =
          described_class.create_or_update_for(
            date: Date.today, range_type: 'month'
          )
        expect(record).to receive(:update_data)
        expect(KpiRecord).to receive(:find_by).and_return record
        described_class.create_or_update_for(
          date: Date.today, range_type: 'month'
        )
      end
    end
  end
  describe '#range_end' do
    context 'for a day range' do
      let(:subject) do
        described_class.new(
          range_type: 'day',
          range_start: DateTime.parse('2020-08-18 00:00:00 PDT')
        )
      end

      it 'gives the expected end date' do
        expect(subject.range_end).to eq DateTime.parse(
             '2020-08-18 23:59:59.999999999 PDT'
           )
      end
    end

    context 'for a month range' do
      let(:subject) do
        described_class.new(
          range_type: 'month',
          range_start: DateTime.parse('2020-08-18 00:00:00 PDT')
        )
      end

      it 'gives the expected end date' do
        expect(subject.range_end).to eq DateTime.parse(
             '2020-08-31 23:59:59.999999999 PDT'
           )
      end
    end
  end

  describe '#update_data' do
    context 'when scope is nil' do
      it 'updates the data value with the output from dashboard data' do
        dd =
          Kpis::DashboardData.new(
            range_start: nil, range_end: nil, range_type: nil
          )
        expect(dd).to receive(:present).and_return({ foo: 'bar' })
        expect(Kpis::DashboardData).to receive(:new).with(
          range_start: subject.range_start,
          range_end: subject.range_end,
          range_type: subject.range_type
        ).and_return dd
        subject.update_data
      end
    end
  end
end
