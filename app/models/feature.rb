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

  def enable_for(owner:)
    return true if enabled_for?(owner: owner)
    record = feature_accesses.create_or_find_by(owner: owner)
    return true if record.enabled?
    record.update(activated_at: Time.current)
  end

  def disable_for(owner:)
    return true if !enabled_for?(owner: owner)
    record = feature_accesses.create_or_find_by(owner: owner)
    return true unless record.enabled?
    record.update(activated_at: nil)
  end

  def enabled_for?(owner:)
    if owner.is_a?(User)
      enabled_users.exists?(id: owner.id)
    elsif owner.is_a?(Team)
      enabled_teams.exists?(id: owner.id)
    end
  end
end
