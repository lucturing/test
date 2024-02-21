module Invitations
  class ExpiryJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        invitation = Invitation.find(id)
        Invitations::Expirer.new(invitation: invitation).process
      else
        Invitation
          .expirable
          .pluck(:id)
          .map { |id| ExpiryJob.perform_later(id: id) }
      end
    end
  end
end
