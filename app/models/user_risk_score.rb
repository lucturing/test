# == Schema Information
#
# Table name: user_risk_scores
#
#  id                 :bigint           not null, primary key
#  account_age_group  :string           default("high"), not null
#  dispute_count      :integer          default(0), not null
#  email_score        :integer
#  has_kyc_data       :boolean          default(FALSE), not null
#  id_analytics_score :integer          default(0), not null
#  phone_number_score :integer          default(0), not null
#  raw                :jsonb            not null
#  reason_code_score  :integer          default(0), not null
#  risk               :string           default("high"), not null
#  sardine_user_score :integer          default(0), not null
#  socure_30_score    :integer          default(0), not null
#  total              :integer          default(0), not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  user_id            :integer          not null
#
# Indexes
#
#  index_user_risk_scores_on_has_kyc_data  (has_kyc_data)
#  index_user_risk_scores_on_risk          (risk)
#  index_user_risk_scores_on_total         (total)
#  index_user_risk_scores_on_user_id       (user_id)
#
class UserRiskScore < ApplicationRecord
  belongs_to :user
end
