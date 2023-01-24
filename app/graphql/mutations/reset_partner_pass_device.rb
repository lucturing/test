module Mutations
  class ResetPartnerPassDevice < BaseMutation
    description 'For returning to pass the phone, this resets the partner temp password so pass the phone can continue'

    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors that occur during initiation'
    field :partner,
          Types::UserType,
          null: true,
          description: 'The partner object'
    field :temp_pass,
          String,
          null: true,
          description:
            'The new temporary password to return to the user account'
    field :existing_pfm,
          Boolean,
          null: true,
          description: 'Whether the partner was an existing pfm user or not'

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('current_user', 'must be signed in')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      unless current_user.onboarding_partner
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('current_user', 'has no partner')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      unless current_user.onboarding_partner.onboarding_status&.include?(
               'pass-device'
             )
        return(
          OpenStruct.new(
            partner: nil,
            errors: [
              error_response(
                'current_user',
                'cannot continue passing the phone'
              )
            ],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      unless current_user.onboarding_partner.pfm_user.present?
        return(
          OpenStruct.new(
            errors: [error_response('current_user', 'something went wrong')],
            partner: nil,
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      temp_pass = nil
      existing_pfm =
        current_user.onboarding_partner.pfm_user.env_initialized_on.present?
      if !existing_pfm &&
           current_user.onboarding_partner.onboarding_status ==
             'pass-device-pre-password'
        temp_pass = SecureRandom.hex
        current_user.onboarding_partner.pfm_user.update(password: temp_pass)
      end

      AnalyticsEvent.create(
        pfm_identity: current_user.onboarding_partner.reportable_identity,
        name: 'reset-partner-pass-phone',
        data: {
          password_reset: temp_pass.present?
        },
        source: 'ruby',
        target: 'mixpanel'
      )

      OpenStruct.new(
        errors: [],
        partner: current_user.onboarding_partner,
        temp_pass: temp_pass,
        existing_pfm: existing_pfm
      )
    end
  end
end
