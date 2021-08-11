# == Schema Information
#
# Table name: transfer_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  obj_ids      :text             default([]), not null, is an Array
#  process_date :date             not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_transfer_digests_on_user_id                   (user_id)
#  index_transfer_digests_on_user_id_and_process_date  (user_id,process_date) UNIQUE
#
FactoryBot.define do
  factory :transfer_digest do
    association(:user)
    process_date { Date.current }
    obj_ids { [] }
  end
end
