module Mutations
  class SendInvitationCode < BaseMutation
    description "Sends a verification code via SMS to verify a Zeta invitation"

    argument :claim_token, String, required: true

    field :errors, [Types::ErrorType] , null: true
    field :ok, Boolean, null: false

    def resolve(claim_token:)
      invitation = Invitation.find_by(claim_token: claim_token)
      return OpenStruct.new(
        ok: false,
        errors: [error_response('claim_token', 'does not exist')]
      ) unless invitation

      invitation.roll_verification_code

      if invitation.deliver_sms
        OpenStruct.new( ok: true, errors: nil )
      else
        OpenStruct.new(
          ok: false,
          errors: [error_response('claim_token', 'could not send code')]
        )
      end
    end
  end
end
