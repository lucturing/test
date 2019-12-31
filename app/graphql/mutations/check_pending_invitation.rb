module Mutations
  class CheckPendingInvitation < BaseMutation
    argument :email, String, required: true

    field :token, String, null: true

    def resolve(email:)
      invitation = Invitation.unclaimed.where('lower(email) = ?', email.downcase).first

      OpenStruct.new(token: invitation&.claim_token)
    end
  end
end
