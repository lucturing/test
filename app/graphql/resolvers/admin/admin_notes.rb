module Resolvers
  module Admin
    class AdminNotes < BaseResolver
      argument :sources, [Types::Input::AdminNoteSourcesType], required: true
      type [Types::AdminNoteType], null: true

      def resolve(sources:)
        return AdminNote.none unless current_admin

        source_objs =
          sources.map do |source_data|
            source_data[:source_type].constantize.find_by(
              id: source_data[:source_id]
            )
          end

        AdminNote.where(source: source_objs)
      end
    end
  end
end
