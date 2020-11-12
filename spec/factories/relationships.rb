# == Schema Information
#
# Table name: relationships
#
#  id              :bigint           not null, primary key
#  active_at       :datetime
#  ended_at        :datetime
#  status          :string
#  user_ids        :text             default([]), is an Array
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  primary_user_id :integer
#
# Indexes
#
#  index_relationships_on_user_ids  (user_ids) UNIQUE
#

FactoryBot.define do
  factory :relationship do
    primary_user { create(:user) }
    user_ids { [primary_user.id, create(:user).id] }
    active_at { Time.now.utc }
  end
end
