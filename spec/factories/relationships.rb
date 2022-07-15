# == Schema Information
#
# Table name: relationships
#
#  id              :bigint           not null, primary key
#  active_at       :datetime
#  ended_at        :datetime
#  gin_user_ids    :text             default([]), is an Array
#  status          :string
#  user_ids        :text             default([]), is an Array
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  primary_user_id :integer
#
# Indexes
#
#  index_relationships_on_gin_user_ids  (gin_user_ids) USING gin
#

FactoryBot.define do
  factory :relationship do
    primary_user { create(:user) }
    user_ids { [primary_user.id, create(:user).id] }
    active_at { Time.now.utc }
  end
end
