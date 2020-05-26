# == Schema Information
#
# Table name: push_events
#
#  id             :bigint           not null, primary key
#  body           :string
#  event          :string           not null
#  meta           :jsonb
#  title          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  push_rollup_id :integer          not null
#  user_id        :integer          not null
#
# Indexes
#
#  index_push_events_on_event           (event)
#  index_push_events_on_meta            (meta)
#  index_push_events_on_push_rollup_id  (push_rollup_id)
#  index_push_events_on_user_id         (user_id)
#

FactoryBot.define do
  factory :push_event do
    user { create(:user) }
    event { "MyString" }
    title { "MyString" }
  end
end
