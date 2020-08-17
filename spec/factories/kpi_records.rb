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
FactoryBot.define do
  factory :kpi_record do
    range_type { 'monthly' }
    range_start_date { Date.today.beginning_of_month }
    data { {} }
  end
end
