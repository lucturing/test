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
#  external_created_at     :datetime
#  external_updated_at     :datetime
#  nacha_body              :jsonb            not null
#  name                    :string
#  related_transaction_ids :text             not null, is an Array
#  risk_score              :string
#  sec_code                :string
#  status                  :string
#  trace_number            :string
#  transaction_code        :string
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  bank_external_id        :string
#  company_external_id     :string
#  external_id             :string
#  org_id                  :string
#  original_transaction_id :string
#
# Indexes
#
#  index_incoming_ach_data_on_account_id_and_effective_date  (account_id,effective_date)
#  index_incoming_ach_data_on_external_id                    (external_id) UNIQUE
#  index_incoming_ach_data_on_original_transaction_id        (original_transaction_id)
#
FactoryBot.define do
  factory :incoming_ach_datum do
    account_id { 1 }
    account_type { "MyString" }
    amount_in_cents { 1 }
    bank_external_id { "MyString" }
    company_desc { "MyString" }
    company_external_id { "MyString" }
    company_name { "MyString" }
    external_created_at { "2023-12-11 17:19:16" }
    description { "MyString" }
    effective_date { "2023-12-11" }
    external_id { "MyString" }
    nacha_body { "MyString" }
    name { "MyString" }
    org_id { "MyString" }
    original_transaction_id { "MyString" }
    related_transaction_ids { "MyText" }
    sec_code { "MyString" }
    status { "MyString" }
    trace_number { "MyString" }
    transaction_code { "MyString" }
    external_updated_at { "2023-12-11 17:19:16" }
  end
end
