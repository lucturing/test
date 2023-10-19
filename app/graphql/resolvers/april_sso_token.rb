module Resolvers
  class AprilSsoToken < BaseResolver
    type String, null: true

    def resolve
      Vault::Adapters::AprilApi
        .adapter
        .post(
          resource: '/v2/authentication/user/authorizeAndGenerateUserAuthCode',
          user: current_user,
          data: {
            partner_id: ENV.fetch('APRIL_PARTNER_ID'),
            partner_secret: ENV.fetch('APRIL_SECRET_KEY'),
            user_id: current_user.email
          }
        )
        &.data
        &.userAuthCode
    end
  end
end
