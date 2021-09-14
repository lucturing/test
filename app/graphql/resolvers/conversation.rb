module Resolvers
  class Conversation < BaseResolver
    argument :id, ID, required: false
    argument :source_type, String, required: false
    argument :source_id, ID, required: false

    type Types::ConversationType, null: true

    def resolve(id: nil, source_type: nil, source_id: nil)
      return nil unless current_user

      if source_type && source_id
        current_user.conversations.find_by(
          source_type: source_type,
          source_id: source_id
        )
      else
        current_user.conversations.find_by(id: id)
      end
    end
  end
end
