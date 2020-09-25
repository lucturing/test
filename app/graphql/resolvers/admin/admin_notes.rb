module Resolvers
  module Admin
    class AdminNotes < BaseResolver
      argument :sources, [Types::Input::AdminNoteSourcesType], required: true
      type [Types::AdminNoteType], null: true

      def resolve(sources:)
        return AdminNote.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::AdminNotes',
          params: { sources: sources },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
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
