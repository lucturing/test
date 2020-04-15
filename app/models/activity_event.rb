# == Schema Information
#
# Table name: activity_events
#
#  id           :bigint           not null, primary key
#  event        :string           not null
#  meta         :jsonb            not null
#  processed_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer
#
# Indexes
#
#  index_activity_events_on_event         (event)
#  index_activity_events_on_processed_at  (processed_at)
#  index_activity_events_on_user_id       (user_id)
#

class ActivityEvent < ApplicationRecord
  belongs_to :user, optional: true
  validates_presence_of :event

  after_create :process

  def process
    Activity::Manager.new(activity_event: self).process
  end
end
