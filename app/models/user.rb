# == Schema Information
#
# Table name: users
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  pfm_user_id :integer          not null
#
# Indexes
#
#  index_users_on_pfm_user_id  (pfm_user_id)
#

class User < ApplicationRecord
  belongs_to :pfm_user

  %i(
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    reportable_events
  ).map do |a|
    delegate a, to: :pfm_user
  end

  def reportable_identity
    pfm_user.reportable_identity ||= Reportable::Identity.create(
      source_type: 'User',
      source_id: pfm_user.id,
      source: self
    )
  end

  def track_event(event:, event_at: Time.now.utc, meta: {})
    reportable_identity.reportable_events.create(
      event: event,
      event_at: event_at,
      meta: {}
    )
  end
end
