module Mutations
  class ResetPartnerPassDevice < BaseMutation
    description 'For returning to pass the phone, this resets the partner temp password so pass the phone can continue'

    field :errors,
          [Types::ErrorType],
          null: true, description: 'Any errors that occur during initiation'
    field :partner,
          Types::UserType,
          null: true, description: 'The partner object'
    field :temp_pass,
          String,
          null: true,
          description:
            'The new temporary password to return to the user account'

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('current_user', 'must be signed in')],
            temp_pass: nil
          )
        )
      end

      unless current_user.partner
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('current_user', 'has no partner')],
            temp_pass: nil
          )
        )
      end

      unless current_user.partner.onboarding_status.include?('pass-device')
        return(
          OpenStruct.new(
            partner: nil,
            errors: [
              error_response(
                'current_user',
                'cannot continue passing the phone'
              )
            ],
            temp_pass: nil
          )
        )
      end

      unless current_user.partner.pfm_user.present?
        return(
          OpenStruct.new(
            errors: [error_response('current_user', 'something went wrong')],
            partner: nil,
            temp_pass: nil
          )
        )
      end

      temp_pass = nil
      if current_user.partner.onboarding_status == 'pass-device-pre-password'
        temp_pass = SecureRandom.hex
        current_user.partner.pfm_user.update(password: temp_pass)
      end

      AnalyticsEvent.create(
        pfm_identity: current_user.partner.reportable_identity,
        name: 'reset-partner-pass-phone',
        data: { password_reset: temp_pass.present? },
        source: 'ruby',
        target: 'mixpanel'
      )

      OpenStruct.new(
        errors: [], partner: current_user.partner, temp_pass: temp_pass
      )
    end
  end
end
