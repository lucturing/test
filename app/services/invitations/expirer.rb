module Invitations
  class Expirer
    attr_reader :invitation

    def initialize(invitation:)
      @invitation = invitation
    end

    def process
      return true if invitation.expired?

      invitation.update(expired_at: Time.current)
    end
  end
end
