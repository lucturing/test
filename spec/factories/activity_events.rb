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

FactoryBot.define do
  factory :activity_event do
    event { 'MyString' }
    user_id { 1 }
    meta { {} }
  end
end
