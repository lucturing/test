module Types
  module Enum
    class ZetaOnboardingStatusType < Base
      graphql_name 'ZetaOnboardingStatus'
      description 'The status code of the user progress through onboarding'

      value 'application_approved'
      value 'application_rejected'
      value 'application_pending'
      value 'awaiting_partner_completion'
      value 'partner_onboarding_incomplete'
      value 'partner_onboarding_submit'
      value 'pass_phone_interrupted'
      value 'primary_invite_sent'
      value 'primary_no_invite_sent'
      value 'primary_onboarding_incomplete'
      value 'primary_onboarding_submit'
    end
  end
end
