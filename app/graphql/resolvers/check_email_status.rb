module Resolvers
  class CheckEmailStatus < BaseResolver
    argument :email, String, required: true

    type Types::EmailStatusType, null: true

    def resolve(email:)
      user = User.find_by_email(email)
      unless user
        response = Heimdall::User.find_by_email(email)&.data
        user = response&.id ? response : nil
      end

      invitation =
        Invitation.unclaimed.where('lower(email) = ?', email.downcase).first

      if invitation && invitation.sender
        return(
          OpenStruct.new(
            authenticatable: user.present?,
            registered: user.present?,
            pending_invitation_token: invitation.claim_token,
            first_name: invitation.sender.pending_partner_first_name,
            partner_first_name: invitation.sender.first_name,
            pending_invitation_type: invitation.invitation_type
          )
        )
      end

      if user
        return(
          OpenStruct.new(
            authenticatable: user.id.present?,
            registered: user.persisted? || false,
            pending_invitation_token: nil,
            first_name: user.first_name,
            partner_first_name: nil,
            pending_invitation_type: nil
          )
        )
      end

      OpenStruct.new(
        authenticatable: false,
        registered: false,
        pending_invitation_token: nil,
        first_name: nil,
        partner_first_name: nil,
        pending_invitation_type: nil
      )
    end
  end
end
