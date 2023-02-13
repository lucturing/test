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
#  processed_at          :datetime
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
    external_created_at { Time.current }
    trait :manual_review do
      outcome { 'Manual Review' }
      outcome_reasons do
        [
          'Denied KYC',
          ['DOB Not Verified', 'Name Not Verified', 'SSN Not Verified'].shuffle
            .first
        ]
      end
    end

    trait :approved do
      outcome { 'Approved' }
    end

    trait :denied do
      outcome { 'Denied' }
    end
  end
end
