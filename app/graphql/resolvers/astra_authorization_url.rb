module Resolvers
  class AstraAuthorizationUrl < BaseResolver
    type String, null: true

    def resolve
      return nil unless current_user

      unless current_user.astra_user_intent_id.present?
        Astra::UserIntents::Creator.new(user: current_user).process
      end

      return nil unless current_user.reload.astra_user_intent_id.present?

      Astra::Utils.authorization_url(
        user_intent_id: current_user.astra_user_intent_id
      )
    end
  end
end
