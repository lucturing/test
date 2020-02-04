# == Schema Information
#
# Table name: comment_read_receipts
#
#  id         :bigint           not null, primary key
#  read_at    :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  comment_id :integer          not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_comment_read_receipts_on_comment_id  (comment_id)
#  index_comment_read_receipts_on_user_id     (user_id)
#

FactoryBot.define do
  factory :comment_read_receipt do
    comment_id { 1 }
    read_at { "2020-02-04 13:23:57" }
  end
end
