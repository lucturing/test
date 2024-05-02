module Sms
  class AdditionalOwnerInvitationLink
    attr_reader :invitation

    def initialize(invitation:)
      @invitation = invitation
    end

    def deliver
      return false unless invitation && invitation.account.present?

      if invitation.existing_user
        SmsLog.create(
          recipient: invitation.existing_user,
          phone_number: invitation.phone_number,
          message: body
        )
      end
      TwilioClient.send(to: invitation.phone_number, message: body)
    end

    # this will return a next.askzeta.com url - @todo
    def body
      "#{invitation.account.owners.map(&:name).to_sentence} invited you to join their Zeta Account. Use this link to accept it: #{invitation.claim_url.gsub('next.', 'card.')}"
    end
  end
end
