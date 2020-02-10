module Resolvers
  class PushSettings < BaseResolver
    type Types::PushSettingsType, null: true

    def resolve
      current_user
    end
  end
end