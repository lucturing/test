module Resolvers
  class Conversation < BaseResolver
    argument :id, ID, required: false
    argument :source_type, String, required: false
    argument :source_id, ID, required: false

    type Types::ConversationType, null: true

    def resolve(id:, source_type:, source_id:)
      return nil unless current_user

      if (params.has_key?(:source_type) && params.has_key?(:source_id))
        current_user.conversations.find_by(
          source_type: params[:source_type], source_id: params[:source_id]
        )
      else
        current_user.conversations.find_by(id: id)
      end
    end
  end
end
