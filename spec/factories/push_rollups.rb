# == Schema Information
#
# Table name: push_rollups
#
#  id              :bigint           not null, primary key
#  delivered_at    :datetime
#  delivered_body  :string
#  delivered_meta  :jsonb            not null
#  delivered_title :string
#  enqueued_at     :datetime
#  event           :string           not null
#  status          :string           default("pending"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  user_id         :integer          not null
#
# Indexes
#
#  index_push_rollups_on_event    (event)
#  index_push_rollups_on_user_id  (user_id)
#

FactoryBot.define do
  factory :push_rollup do
    user { create(:user) }
    event { 'budget' }
  end
end
