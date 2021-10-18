# == Schema Information
#
# Table name: user_complaints
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cx_complaint_id :integer          not null
#  user_id         :integer          not null
#
# Indexes
#
#  index_user_complaints_on_cx_complaint_id  (cx_complaint_id)
#  index_user_complaints_on_user_id          (user_id)
#
FactoryBot.define do
  factory :user_complaint do
  end
end
