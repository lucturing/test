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

class WaitlistSignup < ApplicationRecord
  belongs_to :creator, class_name: 'User', optional: true
  belongs_to :member, polymorphic: true, optional: true
  belongs_to :waitlist

  after_create :notify_team

  def notify_team
    return unless member.is_a?(Team)
    if waitlist.automation_plus?
      member.members.map do |user|
        next if user.id == creator_id
        ActivityEvent.create(
          user: user,
          event: Activity::Waitlists::Enrolled::EVENT,
          meta: {
            waitlist_signup_id: id,
            async: true
          }
        )
      end
      member.accounts.map do |a|
        PusherClient.new.trigger(
          channel: "private-accountUpdate-#{a.id}",
          message: 'account instrumented update'
        )
      end
    end
  end
end
