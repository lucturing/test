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
FactoryBot.define do
  factory :kpi_record do
    range_type { 'monthly' }
    range_start_date { Date.current.beginning_of_month }
    data { {} }
  end
end
