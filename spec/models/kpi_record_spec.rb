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
  let!(:cohort) { create(:cohort, name: 'cohort') }
  let(:subject) do
    described_class.new(
      range_type: 'day',
      range_start: Date.current.beginning_of_day
    )
  end
  describe 'RANGE_TYPES' do
    it 'returns the expected value' do
      expect(KpiRecord::RANGE_TYPES).to eq %w[month day alltime]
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
        described_class.create_or_update_for(date: Date.current)
      }.to raise_error ArgumentError
      expect {
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'month'
        )
      }.to_not raise_error
      expect {
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'month',
          scope: 'cohort'
        )
      }.to_not raise_error
    end

    context 'for a day range' do
      it 'creates a new record with the expected attributes' do
        expect {
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'day'
          )
        }.to change(KpiRecord, :count).by(1)
        kpi = KpiRecord.last
        expect(kpi.data.values).to_not be_empty
        expect(kpi.range_type).to eq 'day'
        expect(kpi.range_start).to eq DateTime.parse(
             "#{Date.current.year}-#{Date.current.month}-#{
               Date.current.day
             } 00:00:00 Pacific Time (US & Canada)"
           )
      end

      it 'doesnt create a new record if there is one existing' do
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'day'
        )
        expect {
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'day'
          )
        }.to_not change(KpiRecord, :count)
      end

      it 'updates the existing record data' do
        record =
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'day'
          )
        expect(record).to receive(:update_data)
        expect(KpiRecord).to receive(:find_by).and_return record
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'day'
        )
      end
    end

    context 'for a month range' do
      it 'creates a new record with the expected attributes' do
        expect {
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'month'
          )
        }.to change(KpiRecord, :count).by(1)
        kpi = KpiRecord.last
        expect(kpi.data.values).to_not be_empty
        expect(kpi.range_type).to eq 'month'
        d = Date.current.beginning_of_month
        expect(kpi.range_start).to eq DateTime.parse(
             "#{d.year}-#{d.month}-#{d.day} 00:00:00 Pacific Time (US & Canada)"
           )
      end

      it 'doesnt create a new record if there is one existing' do
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'month'
        )
        expect {
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'month'
          )
        }.to_not change(KpiRecord, :count)
      end

      it 'updates the existing record data' do
        record =
          described_class.create_or_update_for(
            date: Date.current,
            range_type: 'month'
          )
        expect(record).to receive(:update_data)
        expect(KpiRecord).to receive(:find_by).and_return record
        described_class.create_or_update_for(
          date: Date.current,
          range_type: 'month'
        )
      end
    end
  end
  describe '#range_end' do
    let(:range_start) { Time.now.utc }

    context 'for a day range' do
      let(:subject) do
        described_class.new(range_type: 'day', range_start: range_start)
      end

      it 'gives the expected end date' do
        expect(subject.range_end).to eq range_start + 1.day - 1.second
      end
    end

    context 'for a month range' do
      let(:subject) do
        described_class.new(range_type: 'month', range_start: range_start)
      end

      it 'gives the expected end date' do
        expect(subject.range_end).to eq range_start + 1.month - 1.second
      end
    end
  end

  describe '#update_data' do
    context 'when scope is nil' do
      it 'updates the data value with the output from dashboard data' do
        dd = Kpis::DashboardData.new(range_start: nil, range_end: nil)
        expect(dd).to receive(:present).and_return({ foo: 'bar' })
        expect(Kpis::DashboardData).to receive(:new).with(
          range_start: subject.range_start,
          range_end: subject.range_end
        ).and_return dd
        subject.update_data
      end
    end
  end
end
