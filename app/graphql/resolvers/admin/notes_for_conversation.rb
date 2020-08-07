module Resolvers
  module Admin
    class NotesForConversation < BaseResolver
      argument :id, ID, required: true

      type [Types::AdminNoteType], null: true

      def resolve(id:)
        return AdminNote.none unless current_admin
        convo = Conversation.find_by(id: id)

        unless convo&.assigned_admin_id == current_admin.id
          return AdminNote.none
        end

        AdminNote.where(source: [convo.users.first.relationship, convo])
      end
    end
  end
end
