# == Schema Information
#
# Table name: waitlist_signups
#
#  id          :bigint           not null, primary key
#  member_type :string           not null
#  metadata    :jsonb            not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  creator_id  :integer
#  member_id   :string           not null
#  waitlist_id :integer          not null
#
# Indexes
#
#  index_waitlist_signups_on_member  (member_type,member_id)
#  member_waitlist_idx               (member_id,member_type,waitlist_id) UNIQUE
#

class WaitlistSignup < ApplicationRecord
  belongs_to :user, optional: true # TODO: Remove once column has been dropped
  belongs_to :member, polymorphic: true, optional: true
  belongs_to :waitlist
end
