module Resolvers
  class AstraAuthorizationUrl < BaseResolver
    type String, null: true

    def resolve
      return nil unless current_user

      return nil unless current_user.astra_user_intent_id.present?

      Astra::Utils.authorization_url(
        user_intent_id: current_user.astra_user_intent_id
      ).authorization_url
    end
  end
end
