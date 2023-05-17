module Resolvers
  module Admin
    class SystemLogs < BaseResolver
      argument :id, ID, required: true
      argument :event, String, required: false

      type [Types::SystemLogType], null: true

      def resolve(id:, event: nil)
        return nil unless current_admin

        if event
          ::SystemLog.where(source_id: id, event: event)
        else
          ::SystemLog.where(source_id: id)
        end.order(created_at: :desc)
      end
    end
  end
end
