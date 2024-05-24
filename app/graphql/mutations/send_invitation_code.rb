module Mutations
  class SendInvitationCode < BaseMutation
    description 'Sends a verification code via SMS to verify a Zeta invitation'

    argument :claim_token, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :ok, Boolean, null: false
    field :existing_user, Boolean, null: false
    field :eligible_to_continue, Boolean, null: false

    def resolve(claim_token:)
      invitation = Invitation.find_by(claim_token: claim_token)
      unless invitation
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('claim_token', 'does not exist')],
            existing_user: false,
            eligible_to_continue: false
          )
        )
      end

      validator =
        Invitations::ClaimValidator.new(
          invitation: invitation,
          user: current_user
        )
      if validator.errors.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: validator.errors.map { |k, v| error_response(k, v) },
            existing_user: false,
            eligible_to_continue: false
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
            ],
            existing_user: true,
            eligible_to_continue: false
          )
        )
      end

      invitation.roll_verification_code
      invitation.deliver_sms

      OpenStruct.new(
        ok: true,
        errors: [],
        existing_user: invitation.existing_user.present?,
        eligible_to_continue: true
      )
    end
  end
end
