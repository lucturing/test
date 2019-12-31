module Mailers
  class InvitationMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      invitation = Invitation.find_by(id: id)
      raise SafeJobRetryError unless invitation

      Mailers::InvitePartnerMailer.new(invitation: invitation).deliver
    end
  end
end
