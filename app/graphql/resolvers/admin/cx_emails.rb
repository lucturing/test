module Resolvers
  module Admin
    class CxEmails < BaseResolver
      argument :filter, String, required: false
      type [Types::AdminCxEmailType], null: true

      def resolve(filter: 'open')
        return ::CxEmail.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::CxEmails',
          params: { filter: filter },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        emails = ::CxEmail.all

        if filter == 'archived'
          emails.where.not(archived_at: nil)
        elsif filter == 'orphaned'
          emails.where(conversation_id: nil)
        else
          emails
        end
      end
    end
  end
end
