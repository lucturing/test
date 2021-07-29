# == Schema Information
#
# Table name: analytics_events
#
#  id                     :bigint           not null, primary key
#  data                   :jsonb            not null
#  duuid                  :string
#  ip_address             :string
#  name                   :string           not null
#  processed_at           :datetime
#  source                 :string
#  target                 :string           default("system"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  reportable_identity_id :integer          not null
#  user_id                :integer
#
# Indexes
#
#  index_analytics_events_on_reportable_identity_id  (reportable_identity_id)
#  index_analytics_events_on_user_id                 (user_id)
#
class AnalyticsEvent < ApplicationRecord
  belongs_to :pfm_identity, foreign_key: :reportable_identity_id

  after_create :enqueue_for_processing
  before_create :set_default_source
  after_create :trigger_data_prefetch

  belongs_to :user, optional: true

  alias identity pfm_identity

  def enqueue_for_processing
    Trackers::AnalyticsEventJob.perform_later(id)
  end

  def set_default_source
    self.source = 'ruby' unless source
  end

  def trigger_data_prefetch
    return unless name == 'new-user-session' && user
    Tasks::OverviewPrefetcherJob.perform_later(id: user.id)
  end

  def syndicate
    return false unless user
    if target == 'mixpanel'
      Analytics::Mixpanel
        .new(profile: user.analytics_profile)
        .record_event(event: self)
    end
  end
end
