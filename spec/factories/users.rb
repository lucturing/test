# == Schema Information
#
# Table name: users
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  pfm_user_id :integer          not null
#
# Indexes
#
#  index_users_on_pfm_user_id  (pfm_user_id)
#

FactoryBot.define do
  factory :user do
    pfm_user do
      build(:pfm_user)
    end
  end
end
