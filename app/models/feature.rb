# == Schema Information
#
# Table name: features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  type        :string           default("UserFeature"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_features_on_name  (name) UNIQUE
#
class Feature < ApplicationRecord
  has_many :feature_accesses
  has_many :users,
           through: :feature_accesses,
           source: :owner,
           source_type: 'User'
  has_many :teams,
           through: :feature_accesses,
           source: :owner,
           source_type: 'Team'
  has_many :enabled_feature_accesses,
           -> { enabled },
           class_name: FeatureAccess.name
  has_many :enabled_users,
           through: :enabled_feature_accesses,
           source: :owner,
           source_type: 'User'
  has_many :enabled_teams,
           through: :enabled_feature_accesses,
           source: :owner,
           source_type: 'Team'
end
