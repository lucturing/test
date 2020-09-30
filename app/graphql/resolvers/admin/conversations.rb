module Resolvers
  module Admin
    class Conversations < BaseResolver
      argument :filter, String, required: false
      type [Types::AdminConversationType], null: true

      def resolve(filter: 'open')
        return ::Conversation.none unless current_admin
        AdminLog.create(
          action: 'Resolvers::Admin::Conversations',
          params: { filter: filter },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )
        convos =
          ::Conversation.includes(:comments).order('comments.created_at DESC')
            .where(helpdesk: true)

        convos =
          if filter == 'non_support'
            convos.where(code: ::Conversation::GENERAL_CODE)
          else
            convos.where(code: ::Conversation::SUPPORT_CODE)
          end

        return convos if filter == 'open'

        if filter == 'open'
          convos.where.not(helpdesk_status: 'resolved')
        elsif filter == 'resolved'
          convos.where(helpdesk_status: 'resolved')
        elsif filter == 'unassigned'
          convos.where(helpdesk_status: 'pending')
        elsif filter == 'mine'
          convos.where(assigned_admin_id: current_admin.id)
        elsif filter == 'all' || filter == 'non_support'
          convos
        else
          convos.where(helpdesk_status: filter)
        end
      end
    end
  end
end
