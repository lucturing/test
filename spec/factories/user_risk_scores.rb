# == Schema Information
#
# Table name: user_risk_scores
#
#  id                        :bigint           not null, primary key
#  account_age_score         :integer          default(0), not null
#  dispute_count             :integer          default(0), not null
#  email_match               :boolean          default(FALSE), not null
#  email_score               :integer
#  has_kyc_data              :boolean          default(FALSE), not null
#  id_analytics_id_score     :integer
#  id_analytics_reasons      :text             default([]), not null, is an Array
#  id_analytics_score        :integer          default(0), not null
#  oldest_account_created_at :datetime
#  phone_match               :boolean          default(FALSE), not null
#  phone_number_score        :integer          default(0), not null
#  raw                       :jsonb            not null
#  reason_code_score         :integer          default(0), not null
#  risk                      :string           default("high"), not null
#  sardine_user_risk         :string
#  sardine_user_score        :integer          default(0), not null
#  socure_30_score           :integer          default(0), not null
#  socure_raw_score          :decimal(5, 5)
#  socure_reasons            :text             default([]), not null, is an Array
#  total                     :integer          default(0), not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_user_risk_scores_on_has_kyc_data  (has_kyc_data)
#  index_user_risk_scores_on_risk          (risk)
#  index_user_risk_scores_on_total         (total)
#  index_user_risk_scores_on_user_id       (user_id)
#
FactoryBot.define do
  factory :user_risk_score do
    user_id { 1 }
    phone_number_score { 1 }
    id_analytics_score { 1 }
    socure_30_score { 1 }
    reason_code_score { 1 }
    sardine_user_score { 1 }
    dispute_count { 1 }
    account_age_level { "MyString" }
    total { 1 }
    raw { "" }
  end
end
