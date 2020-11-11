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
class KpiRecord < ApplicationRecord
  RANGE_TYPES = %w[month day alltime]
  TZ_CODE = 'Pacific Time (US & Canada)'

  def self.adjusted_date_for_range(date:, range_type:)
    range_start =
      if range_type == 'month'
        date.beginning_of_month
      elsif range_type == 'day'
        date.beginning_of_day
      elsif range_type == 'alltime'
        DateTime.parse('01-01-2020').beginning_of_day
      end

    range_start =
      DateTime.parse(
        "#{range_start.year}-#{range_start.month}-#{range_start.day} 00:00 #{
          TZ_CODE
        }"
      ).in_time_zone('UTC')
  end

  def self.create_or_update_for(date:, range_type:, scope: nil)
    range_start = adjusted_date_for_range(date: date, range_type: range_type)

    record =
      find_by(range_start: range_start, range_type: range_type, scope: scope) ||
        create(range_start: range_start, range_type: range_type, scope: scope)
    record.update_data
    record
  end

  def aggregator
    @aggregator ||=
      if scope
        Kpis::CohortEngagementData.new(
          range_start: range_start, range_end: range_end, cohort: scope
        )
      else
        Kpis::DashboardData.new(range_start: range_start, range_end: range_end)
      end
  end

  def update_data
    update(data: aggregator.present)
  end

  def range_end
    @range_end =
      if range_type == 'day'
        range_start + 1.day - 1.second
      elsif range_type == 'month'
        range_start + 1.month - 1.second
      elsif range_type == 'alltime'
        range_start + 2.years - 1.second
      else
        range_start
      end.in_time_zone('UTC')
  end

  def presenter
    obj =
      scope.nil? ? KpiRecords::DashboardPresenter : KpiRecords::CohortPresenter
    obj.new(record: self)
  end

  def last_sibling
    return nil if range_type == 'alltime'
    return @last_sibling if @last_sibling
    modifier = range_type == 'month' ? 1.month : 1.day
    return nil unless modifier
    @last_sibling =
      KpiRecord.find_by(
        range_start: (range_start - modifier),
        scope: scope,
        range_type: range_type
      )
  end
end
