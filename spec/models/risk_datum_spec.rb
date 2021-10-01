# == Schema Information
#
# Table name: risk_data
#
#  id          :bigint           not null, primary key
#  result      :jsonb            not null
#  source_type :string           not null
#  system      :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :integer          not null
#
# Indexes
#
#  index_risk_data_on_source_id_and_source_type  (source_id,source_type)
#
require 'rails_helper'

RSpec.describe RiskDatum, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
