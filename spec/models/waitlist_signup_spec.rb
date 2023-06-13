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
#  member_id   :integer          not null
#  waitlist_id :integer          not null
#
# Indexes
#
#  index_waitlist_signups_on_member  (member_type,member_id)
#  member_waitlist_idx               (member_id,member_type,waitlist_id) UNIQUE
#

require 'rails_helper'

RSpec.describe WaitlistSignup, type: :model do
  let(:waitlist) { create(:waitlist, name: 'automation_plus') }
  let(:account) { create(:account) }
  let(:subject) do
    build(
      :waitlist_signup,
      member: account.team,
      creator: account.users.first,
      waitlist: waitlist
    )
  end
end
