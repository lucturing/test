# == Schema Information
#
# Table name: risk_assessments
#
#  id           :bigint           not null, primary key
#  nsf_score    :integer
#  reason       :string
#  reason_codes :text             default([]), is an Array
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  transfer_id  :bigint
#
# Indexes
#
#  index_risk_assessments_on_transfer_id  (transfer_id)
#
class RiskAssessment < ApplicationRecord
  belongs_to :transfer
end
