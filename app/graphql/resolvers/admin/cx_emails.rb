module Resolvers
  module Admin
    class CxEmails < BaseResolver
      argument :filter, String, required: false
      argument :conversation_id, ID, required: false

      type [Types::AdminCxEmailType], null: true

      def resolve(filter: 'all', conversation_id: nil)
        return ::CxEmail.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::CxEmails',
          params: { filter: filter },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        emails =
          if conversation_id
            ::CxEmail.where(conversation_id: conversation_id)
          else
            ::CxEmail.all
          end.where(root_email_id: nil)

        if filter == 'archived'
          emails.where.not(archived_at: nil)
        elsif filter == 'orphaned'
          emails.where(conversation_id: nil, archived_at: nil)
        elsif filter == 'all_no_archive'
          emails.where(archived_at: nil)
        else
          emails
        end
      end
    end
  end
end
