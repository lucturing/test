module Resolvers
  class CheckEmailStatus < BaseResolver
    argument :email, String, required: true

    type Types::EmailStatusType, null: true

    def resolve(email:)
      pfm_user = PfmUser.find_by(email: email)
      user = pfm_user&.user
      invitation = Invitation.unclaimed.where('lower(email) = ?', email.downcase).first

      OpenStruct.new(
        authenticatable: pfm_user.present?,
        registered: user.present?,
        pending_invitation_token: invitation&.claim_token,
        first_name: user&.first_name,
        partner_first_name: user&.partner&.first_name
      )
    end
  end
end