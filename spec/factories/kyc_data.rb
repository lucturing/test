# == Schema Information
#
# Table name: kyc_data
#
#  id                    :bigint           not null, primary key
#  alloy                 :jsonb
#  alloy_full            :jsonb
#  apply_true            :string
#  external_created_at   :datetime
#  external_updated_at   :datetime
#  middesk               :jsonb
#  middesk_full          :jsonb
#  outcome               :string
#  outcome_reasons       :text             default([]), is an Array
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  external_id           :string
#  object_id             :string
#  person_application_id :integer
#
# Indexes
#
#  index_kyc_data_on_external_id            (external_id) UNIQUE
#  index_kyc_data_on_object_id              (object_id) UNIQUE
#  index_kyc_data_on_person_application_id  (person_application_id)
#
FactoryBot.define do
  factory :kyc_datum do
    person_application_id { 1 }
    object_id { "MyString" }
    middesk_full { "" }
    middesk { "" }
    apply_true { "MyString" }
    external_updated_at { "2021-09-02 14:50:17" }
    external_id { "MyString" }
    alloy_full { "" }
    alloy { "" }
    external_created_at { "2021-09-02 14:50:17" }
  end
end
