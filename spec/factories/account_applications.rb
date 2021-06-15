# == Schema Information
#
# Table name: account_applications
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  bank_client            :string           default("miser"), not null
#  canary_reviewer_type   :integer
#  demo                   :boolean          default(FALSE), not null
#  idempotency_key        :string           not null
#  kyc_status             :jsonb            not null
#  person_application_ids :text             default([]), not null, is an Array
#  product                :string           not null
#  response               :string
#  response_status_code   :string
#  response_timestamp     :datetime
#  status                 :string           default("pending"), not null
#  user_ids               :text             is an Array
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :integer
#  archiver_id            :integer
#  canary_reviewer_id     :integer
#  tp_id                  :string
#
# Indexes
#
#  acct_app_canary_reviewed                              (canary_reviewer_id,canary_reviewer_type)
#  index_account_applications_on_account_id              (account_id)
#  index_account_applications_on_archived_at             (archived_at)
#  index_account_applications_on_demo                    (demo)
#  index_account_applications_on_idempotency_key         (idempotency_key) UNIQUE
#  index_account_applications_on_person_application_ids  (person_application_ids) USING gin
#  index_account_applications_on_product                 (product)
#  index_account_applications_on_status                  (status)
#  index_account_applications_on_user_ids                (user_ids) USING gin
#

FactoryBot.define do
  factory :account_application do
    user_ids { [create(:user).id, create(:user).id] }
    product { 'primary_checking' }
  end
end
