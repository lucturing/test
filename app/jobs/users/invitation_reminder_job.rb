module Users
  class InvitationReminderJob < ActiveJob::Base
    queue_as :low

    def perform
      Invitation.unclaimed.where('created_at < ?', 5.days.ago).map do |invitation|
        InvitationMailer.reminder(invitation).deliver
      end
    end
  end
end
