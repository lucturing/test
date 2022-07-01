# == Schema Information
#
# Table name: analytics_profiles
#
#  id                     :bigint           not null, primary key
#  branch_3p              :string
#  branch_ad_format       :string
#  branch_ad_partner_name :string
#  branch_ad_set_name     :string
#  branch_campaign        :string
#  branch_campaign_type   :string
#  branch_channel         :string
#  branch_feature         :string
#  branch_publisher_name  :string
#  claimed_invitation_at  :datetime
#  invited_partner_at     :datetime
#  last_synced_at         :datetime
#  signup_flow            :string
#  signup_modality        :string
#  sync_target            :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  branch_ad_account_id   :string
#  branch_ad_partner_id   :string
#  branch_ad_set_id       :string
#  branch_campaign_id     :string
#  external_id            :string           not null
#  user_id                :integer          not null
#
# Indexes
#
#  index_analytics_profiles_on_external_id              (external_id) UNIQUE
#  index_analytics_profiles_on_user_id                  (user_id)
#  index_analytics_profiles_on_user_id_and_sync_target  (user_id,sync_target) UNIQUE
#
class AnalyticsProfile < ApplicationRecord
  belongs_to :user

  validates_presence_of :sync_target, :external_id, :user_id

  after_create :sync_async

  def sync
    return true
  end

  def sync_async
    Trackers::ProfileSyncJob.perform_later(id: id)
  end

  def update_if_nil(params)
    update(params.delete_if { |k, _v| !send(k).nil? })
  end

  def sync_marketing_data
    Users::HiveSubscribeJob.perform_later(id: user_id)
  end
end
