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
    return false unless features != nil
    update(features: features)
    users.update_all(features: features)
  end

  def add_user_by_email(email)
    u = PfmUser.find_by(email: email)&.user
    return false unless u
    return true if u.cohort == self && u.partner.cohort == self
    u.update(cohort: self)
    u.partner.update(cohort: self)
  end

  def add_users_by_emails(emails)
    emails.map do |email|
      u = PfmUser.find_by(email: email)&.user
      return false unless u
      return true if u.cohort == self && u.partner.cohort == self
      u.update(cohort: self, features: (u.features + features).uniq)
      u.partner.update(
        cohort: self, features: (u.partner.features + features).uniq
      )
    end
  end
end
