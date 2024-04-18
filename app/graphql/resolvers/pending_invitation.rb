module Resolvers
  class PendingInvitation < BaseResolver
    argument :claim_token, String, required: true

    type Types::PendingInvitationType, null: true

    def resolve(claim_token:)
      Invitation.new_account.unclaimed.find_by(claim_token: claim_token) ||
        Invitation.additional.full_claim_eligible.find_by(
          claim_token: claim_token
        )
    end
  end
end
