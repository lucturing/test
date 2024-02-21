module Mutations
  class SendInvitationCode < BaseMutation
    description 'Sends a verification code via SMS to verify a Zeta invitation'

    argument :claim_token, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false

    def resolve(claim_token:)
      invitation = Invitation.find_by(claim_token: claim_token)
      unless invitation
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('claim_token', 'does not exist')]
          )
        )
      end

      unless invitation.claim_started_at
        invitation.update(claim_started_at: Time.current)
      end

      validator = Invitations::ClaimValidator.new(invitation: invitation)
      if validator.errors.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: validator.errors.map { |k, v| error_response(k, v) }
          )
        )
      end

      if invitation.existing_user &&
           invitation.existing_user.accounts.open.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'user_requires_mobile',
                'It looks like you already have a Zeta account. Please go to your mobile app to continue.'
              )
            ]
          )
        )
      end

      invitation.roll_verification_code

      invitation.deliver_sms

      OpenStruct.new(ok: true, errors: [])
    end
  end
end
