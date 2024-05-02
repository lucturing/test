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
#  reportable_identity_id :integer
#  user_id                :integer
#
# Indexes
#
#  index_analytics_events_on_reportable_identity_id  (reportable_identity_id)
#  index_analytics_events_on_user_id                 (user_id)
#
class AnalyticsEvent < ApplicationRecord
  after_create :enqueue_for_processing
  before_create :set_default_source
  after_create :trigger_data_prefetch

  belongs_to :user, optional: true
  has_one :analytics_profile, through: :user

  def enqueue_for_processing
    Trackers::AnalyticsEventJob.perform_later(id)
  end

  def set_default_source
    self.source = 'ruby' unless source
  end

  def trigger_data_prefetch
    return unless name == 'new-user-session' && user
    Tasks::OverviewPrefetcherJob.perform_later(id: user.id)
    if user.created_at.before?(8.hours.ago)
      Engagement::UserProfileUpdaterJob.perform_later(user_id: user.id)
    end
  end

  def update_analytics_profile
    return unless analytics_profile.present?

    event_data =
      begin
        data&.with_indifferent_access || {}
      rescue StandardError
        {}
      end
    update_params = {
      signup_flow: name == 'sign-up' ? event_data['path'] : nil,
      signup_modality:
        name.in?(%w[create-account account-secured]) ? source : nil,
      claimed_invitation_at: event_data['path'] == 'invite' ? created_at : nil,
      invited_partner_at: name == 'partner-invite-sent' ? created_at : nil
    }
    analytics_profile.update_if_nil(update_params.compact)
  end

  def handler
    if name.include?('partner') && name.include?('offer')
      Analytics::Handlers::PartnerOffers
    end
  end

  def syndicate
    return false unless user
    handler.new(analytics_event: self).process if handler
  end
end
