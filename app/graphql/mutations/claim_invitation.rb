module Mutations
  class ClaimInvitation < BaseMutation
    description 'Validates the 2FA code to verify a Zeta invitation'

    argument :claim_token, String, required: true
    argument :verification_code, String, required: false
    argument :duuid, String, required: false
    argument :platform, String, required: false
    argument :device_name, String, required: false
    argument :os_platform, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :auth_token, String, null: true
    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true
    field :temp_pass, String, null: true

    def resolve(
      claim_token:,
      verification_code: nil,
      duuid: nil,
      platform: 'mobile',
      device_name: nil,
      os_platform: nil
    )
      invitation = Invitation.find_by(claim_token: claim_token)

      unless invitation
        return(
          OpenStruct.new(
            errors: [error_response('claim_token', 'does not exist')],
            user: nil,
            auth_token: nil,
            temp_pass: nil,
            invitation: nil
          )
        )
      end

      if invitation.new_joint? && !verification_code.present?
        return(
          OpenStruct.new(
            errors: [
              error_response(
                'verification_code',
                'Must be provided to claim this invitation.'
              )
            ],
            user: nil,
            auth_token: nil,
            temp_pass: nil,
            invitation: nil
          )
        )
      end

      claimer =
        if invitation.additional_owner?
          Invitations::AdditionalOwnerClaimer.new(
            invitation: invitation,
            user: current_user,
            verification_code: verification_code,
            duuid: duuid,
            request_ip: request_ip,
            os_platform: os_platform,
            device_name: device_name
          )
        else
          Invitations::Claimer.new(
            invitation: invitation,
            current_user: current_user,
            verification_code: verification_code,
            duuid: duuid,
            request_ip: request_ip,
            os_platform: os_platform,
            device_name: device_name
          )
        end

      claimer.process

      if claimer.errors.empty?
        OpenStruct.new(
          errors: [],
          user: claimer.user,
          auth_token: claimer.auth_token,
          temp_pass: claimer.temp_pass,
          invitation: invitation
        )
      else
        OpenStruct.new(
          errors:
            claimer.errors.map do |e|
              error_response(e.keys.first, e.values.first)
            end,
          user: nil,
          auth_token: nil,
          temp_pass: nil,
          invitation: nil
        )
      end
    end
  end
end
