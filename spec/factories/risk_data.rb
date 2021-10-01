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
FactoryBot.define do
  factory :risk_datum do
    source_id { 1 }
    source_type { "MyString" }
    result { "" }
    system { "MyString" }
  end
end
