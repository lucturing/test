module Invitations
  class AdditionalOwnerReminderJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        invitation = Invitation.find_by(id: id)
        return unless invitation
        InvitationMailer.additional_owner_invited_reminder(invitation).deliver
      else
        Invitation
          .additional
          .unclaimed
          .not_deleted
          .not_expired
          .where(
            created_at: [
              3.days.ago.beginning_of_day..3.days.ago.end_of_day,
              7.days.ago.beginning_of_day..7.days.ago.end_of_day
            ]
          )
          .pluck(:id)
          .map { |id| AdditionalOwnerReminderJob.perform_later(id: id) }
      end
    end
  end
end
