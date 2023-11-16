# == Schema Information
#
# Table name: feature_accesses
#
#  id           :bigint           not null, primary key
#  activated_at :datetime
#  owner_type   :string           default("User"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  admin_id     :bigint
#  feature_id   :bigint           not null
#  owner_id     :bigint           not null
#
# Indexes
#
#  feature-access-uniq                                (owner_id,owner_type,feature_id) UNIQUE
#  index_feature_accesses_on_admin_id                 (admin_id)
#  index_feature_accesses_on_feature_id               (feature_id)
#  index_feature_accesses_on_owner_id                 (owner_id)
#  index_feature_accesses_on_owner_id_and_owner_type  (owner_id,owner_type)
#
# Foreign Keys
#
#  fk_rails_...  (feature_id => features.id)
#
class FeatureAccess < ApplicationRecord
  belongs_to :owner, polymorphic: true
  belongs_to :feature
  belongs_to :admin, optional: true

  scope :enabled, -> { where.not(activated_at: nil) }

  after_commit :notify_user, if: :saved_change_to_activated_at?
  after_commit :trigger_updates, if: :saved_change_to_activated_at?

  def enabled?
    activated_at?
  end

  def notify_user
    return unless enabled?
    unless owner.is_a?(Team) && owner.active? &&
             feature.try(:paycheck_automation?)
      return
    end
    owner.members.map do |user|
      # ActivityEvent.create(
      #   user: user,
      #   event: Activity::AutomationPlus::Enabled::EVENT,
      #   meta: {
      #     async: true,
      #     team_id: owner_id,
      #     feature_access_id: id
      #   }
      # )
    end
  end

  def trigger_updates
    return unless owner.is_a?(Team)
    owner.accounts.map do |a|
      PusherClient.new.trigger(
        channel: "private-accountUpdate-#{a.id}",
        message: 'account instrumented update'
      )
    end
  end
end
