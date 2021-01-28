module Resolvers
  class CheckEmailStatus < BaseResolver
    argument :email, String, required: true

    type Types::EmailStatusType, null: true

    def resolve(email:)
      pfm_user = PfmUser.find_by(email: email)
      user = pfm_user&.user
      invitation =
        Invitation.unclaimed.where('lower(email) = ?', email.downcase).first

      if invitation && invitation.sender
        return(
          OpenStruct.new(
            authenticatable: pfm_user.present?,
            registered: user.present?,
            pending_invitation_token: invitation.claim_token,
            first_name: invitation.sender.pending_partner_first_name,
            partner_first_name: invitation.sender.first_name,
            beta_listed: true
          )
        )
      end

      if user
        return(
          OpenStruct.new(
            authenticatable: pfm_user.present?,
            registered: user.present?,
            pending_invitation_token: nil,
            first_name: user&.first_name,
            partner_first_name: nil,
            beta_listed: true
          )
        )
      end

      beta_listed =
        email.include?('askzeta.com') || pfm_user.present? ||
          BetaEmail.where('lower(email) = ?', email.downcase).exists?

      if pfm_user
        return(
          OpenStruct.new(
            authenticatable: pfm_user.present?,
            registered: user.present?,
            pending_invitation_token: nil,
            first_name: pfm_user&.first_name,
            partner_first_name: nil,
            beta_listed: beta_listed
          )
        )
      end

      OpenStruct.new(
        authenticatable: false,
        registered: false,
        pending_invitation_token: nil,
        first_name: nil,
        partner_first_name: nil,
        beta_listed: beta_listed
      )
    end
  end
end
