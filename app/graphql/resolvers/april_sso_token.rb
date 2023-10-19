module Resolvers
  class AprilSsoToken < BaseResolver
    type String, null: true

    def resolve
      Vault::Adapters::AprilApi
        .adapter
        .post(
          resource: '/v2/authentication/user/generateUserAuthCode',
          user: current_user
        )
        &.data
        &.userAuthCode
    end
  end
end
