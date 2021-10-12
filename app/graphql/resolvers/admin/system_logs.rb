module Resolvers
  module Admin
    class SystemLogs < BaseResolver
      DEFAULT_EVENT = 'account_auto_locked'
      argument :id, ID, required: true
      argument :event, String, required: false

      type [Types::SystemLogType], null: true

      def resolve(id:, event: DEFAULT_EVENT)
        return nil unless current_admin

        ::SystemLog.where(object_id: id, event: event)
      end
    end
  end
end
