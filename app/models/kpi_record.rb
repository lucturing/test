# == Schema Information
#
# Table name: kpi_records
#
#  id         :bigint           not null, primary key
#  data       :jsonb            not null
#  range_type :string           not null
#  start_date :date             not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_kpi_records_on_range_type_and_start_date  (range_type,start_date)
#
class KpiRecord < ApplicationRecord
  RANGE_TYPES = %w[monthly daily]

  def self.find_or_update_for(date:, range_type:)
    record =
      find_by(start_date: date, range_type: range_type) ||
        create(start_date: date, range_type: range_type)
    record.update_data
  end
end
