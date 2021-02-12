module Users
  class InvitationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Invitation.unclaimed.where('created_at < ?', 5.days.ago)
        .map { |invitation| InvitationMailer.reminder(invitation).deliver }
      Invitation.unclaimed.where(
        created_at: 2.days.ago.beginning_of_day..2.days.ago.end_of_day
      ).map { |invitation| InvitationMailer.early_reminder(invitation).deliver }
    end
  end
end
