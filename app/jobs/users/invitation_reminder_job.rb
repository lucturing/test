module Users
  class InvitationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Invitation
        .unclaimed
        .where(created_at: 5.days.ago.beginning_of_day..5.days.ago.end_of_day)
        .map do |invitation|
          InvitationMailer.reminder(invitation, invitation.email).deliver
          InvitationMailer.reminder(invitation, invitation.sender.email).deliver
        end

      Invitation
        .unclaimed
        .where(created_at: 2.days.ago.beginning_of_day..2.days.ago.end_of_day)
        .map do |invitation|
          InvitationMailer.early_reminder(invitation).deliver
        end
    end
  end
end
