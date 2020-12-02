# == Schema Information
#
# Table name: cohorts
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(FALSE), not null
#  features   :text             default([]), not null, is an Array
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_cohorts_on_active  (active)
#  index_cohorts_on_name    (name)
#
class Cohort < ApplicationRecord
  has_many :users

  def update_features(features)
    return false unless features.present?
    update(features: features)
    users.update_all(features: features)
  end
end
