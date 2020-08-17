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
require 'rails_helper'

RSpec.describe KpiRecord, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
