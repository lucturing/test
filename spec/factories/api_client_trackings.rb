# == Schema Information
#
# Table name: api_client_trackings
#
#  id             :bigint           not null, primary key
#  deactivated_at :datetime
#  source_type    :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  api_client_id  :integer          not null
#  source_id      :integer          not null
#
# Indexes
#
#  index_api_client_trackings_on_api_client_id              (api_client_id)
#  index_api_client_trackings_on_deactivated_at             (deactivated_at)
#  index_api_client_trackings_on_source_id_and_source_type  (source_id,source_type)
#
FactoryBot.define do
  factory :api_client_tracking do
    api_client_id { 1 }
    source_id { 1 }
    souce_type { "MyString" }
    deactivated_at { "2021-03-02 13:46:04" }
  end
end
