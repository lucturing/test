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
FactoryBot.define do
  factory :cohort do
    name { 'Team Cohort!' }
    features { ['a'] }
    active { false }
  end
end
