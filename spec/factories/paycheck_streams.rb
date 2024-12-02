# == Schema Information
#
# Table name: paycheck_streams
#
#  id                      :bigint           not null, primary key
#  archived_at             :datetime
#  archiver_type           :string
#  average_amount_in_cents :integer
#  cached_schedule         :jsonb
#  company_desc            :string           not null
#  company_name            :string
#  day_one                 :integer          not null
#  day_two                 :integer
#  first_occurrence_at     :date             not null
#  frequency               :string           not null
#  last_occurrence_at      :date             not null
#  latest_amount_in_cents  :integer
#  name                    :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :bigint           not null
#  archiver_id             :bigint
#  company_external_id     :string           not null
#  owner_id                :bigint
#
# Indexes
#
#  index_paycheck_streams_on_account_id                       (account_id)
#  index_paycheck_streams_on_archived_at                      (archived_at)
#  index_paycheck_streams_on_archiver                         (archiver_type,archiver_id)
#  index_paycheck_streams_on_cached_schedule                  (cached_schedule) USING gin
#  index_paycheck_streams_on_company_and_name_and_account_id  (company_external_id,name,company_name,account_id) UNIQUE
#  index_paycheck_streams_on_owner_id                         (owner_id)
#
FactoryBot.define do
  factory :paycheck_stream do
    association :account
    company_desc { Faker::Company.name }
    company_name { company_desc }
    day_one { 1 }
    day_two { 15 }
    first_occurrence_at { Date.current }
    frequency { 'every_other_week' }
    last_occurrence_at { Date.current }
    average_amount_in_cents { 100_00 }
    latest_amount_in_cents { 100_00 }
    name { account&.users&.first&.name || Faker::Name.name }
    company_external_id { SecureRandom.uuid }

    trait :with_incoming_ach_datum do
      before(:create) do |paycheck_stream|
        create(:incoming_ach_datum,
               name: paycheck_stream.name,
               company_desc: paycheck_stream.company_desc,
               company_name: paycheck_stream.company_name,
               company_external_id: paycheck_stream.company_external_id,
               account: paycheck_stream.account)
      end

      after(:create) do |paycheck_stream|
        ::IncomingAchDatum.where(
          name: paycheck_stream.name,
          company_desc: paycheck_stream.company_desc,
          company_name: paycheck_stream.company_name,
          company_external_id: paycheck_stream.company_external_id,
          account: paycheck_stream.account
        ).map { |incoming_ach_datum| incoming_ach_datum.update(paycheck_stream:) }
      end
    end
  end
end
