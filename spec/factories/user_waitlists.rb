# == Schema Information
#
# Table name: user_waitlists
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  user_id     :integer          not null
#  waitlist_id :integer          not null
#
# Indexes
#
#  index_user_waitlists_on_user_id_and_waitlist_id  (user_id,waitlist_id) UNIQUE
#

FactoryBot.define do
  factory :user_waitlist do
    user_id { 1 }
    waitlist_id { 1 }
  end
end
