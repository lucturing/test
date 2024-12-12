module Resolvers
  class AprilInappToken < BaseResolver
    type String, null: true

    argument :application_name, String, required: false

    def resolve(application_name: 'FILING')
      Vault::Adapters::AprilApi
        .adapter
        .post(
          resource: '/v2/authentication/user/authorizeAndGenerateUserAuthCode',
          user: current_user,
          data: {
            partner_id: ENV.fetch('APRIL_PARTNER_ID'),
            partner_secret: ENV.fetch('APRIL_SECRET_KEY'),
            user_id: current_user.email,
            tax_year: application_name == 'FILING' ? TaxFiling.current_filing_year : TaxFiling.current_filing_year + 1,
            create_user_if_missing: true,
            application_name:
          }
        )
        &.data
        &.userAccessToken
    end
  end
end
