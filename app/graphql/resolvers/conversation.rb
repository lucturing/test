module Resolvers
  class Conversation < BaseResolver
    argument :id, ID, required: true

    type Types::ConversationType, null: true

    def resolve(id:)
      return nil unless current_user
      current_user.conversations.find_by(id: id)
    end
  end
end