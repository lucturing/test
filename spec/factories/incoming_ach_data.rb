# == Schema Information
#
# Table name: incoming_ach_data
#
#  id                      :bigint           not null, primary key
#  account_type            :string
#  amount_in_cents         :integer          not null
#  company_desc            :string
#  company_name            :string
#  confidence_scores       :jsonb            not null
#  description             :string
#  direction               :string
#  effective_date          :date
#  enriched_at             :datetime
#  external_created_at     :datetime
#  external_updated_at     :datetime
#  nacha_body              :jsonb            not null
#  name                    :string
#  paycheck_detected       :boolean          default(FALSE), not null
#  related_transaction_ids :text             not null, is an Array
#  risk_score              :string
#  sec_code                :string
#  status                  :string
#  trace_number            :string
#  transaction_code        :string
#  vendor_name             :string
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  bank_external_id        :string
#  company_external_id     :string
#  external_id             :string
#  org_id                  :string
#  original_transaction_id :string
#  paycheck_stream_id      :bigint
#  vendor_id               :integer
#  vendor_matcher_id       :integer
#
# Indexes
#
#  index_incoming_ach_data_on_account_id_and_effective_date  (account_id,effective_date)
#  index_incoming_ach_data_on_external_id                    (external_id) UNIQUE
#  index_incoming_ach_data_on_name_company_id_account_id     (name,company_external_id,account_id)
#  index_incoming_ach_data_on_original_transaction_id        (original_transaction_id)
#  index_incoming_ach_data_on_paycheck_stream_id             (paycheck_stream_id)
#  index_incoming_ach_data_on_status                         (status)
#
FactoryBot.define do
  factory :incoming_ach_datum do
    amount_in_cents { rand(1000..100_000) }
    company_name { Faker::Company.name }
    company_external_id { SecureRandom.uuid }
    company_desc { Faker::Company.catch_phrase }
    description { Faker::Lorem.sentence }
    direction { IncomingAchDatum::INCOMING_DIRECTION }
    effective_date { Date.current }
    external_created_at { Time.current }
    external_updated_at { Time.current }
    name { Faker::Name.name }
    related_transaction_ids { [] }
    account { create(:account) }
    status { IncomingAchDatum::PENDING_STATUS }

    trait :debit do
      direction { IncomingAchDatum::OUTGOING_DIRECTION }
    end

    trait :credit do
      direction { IncomingAchDatum::INCOMING_DIRECTION }
    end
  end
end
