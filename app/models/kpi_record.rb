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
  RANGE_TYPES = %w[month day]
  TZ_CODE = 'Pacific Time (US & Canada)'

  def self.create_or_update_for(date:, range_type:, scope: nil)
    range_start =
      if range_type == 'month'
        date.beginning_of_month
      elsif range_type == 'day'
        date.beginning_of_day
      end

    range_start =
      DateTime.parse(
        "#{range_start.year}-#{range_start.month}-#{range_start.day} 00:00 #{
          TZ_CODE
        }"
      ).in_time_zone('UTC')

    record =
      find_by(range_start: range_start, range_type: range_type, scope: scope) ||
        create(range_start: range_start, range_type: range_type, scope: scope)
    record.update_data
    record
  end

  def update_data
    update(
      data:
        Kpis::DashboardData.new(
          range_start: range_start, range_end: range_end, range_type: range_type
        ).present
    )
  end

  def range_end
    @range_end =
      if range_type == 'day'
        range_start.in_time_zone(TZ_CODE).end_of_day
      elsif range_type == 'month'
        range_start.in_time_zone(TZ_CODE).end_of_month
      else
        range_start
      end.in_time_zone('UTC')
  end
end
