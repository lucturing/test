# == Schema Information
#
# Table name: push_events
#
#  id             :bigint           not null, primary key
#  body           :string
#  event          :string
#  meta           :jsonb            not null
#  priority       :string           default("default")
#  title          :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  push_rollup_id :integer
#  user_id        :integer
#
# Indexes
#
#  index_push_events_on_event           (event)
#  index_push_events_on_push_rollup_id  (push_rollup_id)
#  index_push_events_on_user_id         (user_id)
#

class PushEvent < ApplicationRecord
  enum priority: { default: 'default', high: 'high' }
  belongs_to :push_rollup
  belongs_to :user
end
