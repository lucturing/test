# == Schema Information
#
# Table name: waitlist_signups
#
#  id          :bigint           not null, primary key
#  member_type :string
#  metadata    :jsonb            not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  member_id   :bigint
#  user_id     :integer
#  waitlist_id :integer          not null
#
# Indexes
#
#  index_waitlist_signups_on_member                   (member_type,member_id)
#  index_waitlist_signups_on_user_id_and_waitlist_id  (user_id,waitlist_id) UNIQUE
#

FactoryBot.define do
  factory :waitlist_signup do
    member_id { 1 }
    member_type { 'User' }
    waitlist_id { 1 }
  end
end
