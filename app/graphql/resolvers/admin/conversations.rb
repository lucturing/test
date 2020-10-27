module Resolvers
  module Admin
    class Conversations < BaseResolver
      PER_PAGE = 50

      argument :filter, String, required: false
      argument :page, Integer, required: false
      type Types::AdminConversationsPaginationType, null: true

      def resolve(filter: 'open', page: 1)
        unless current_admin
          return OpenStruct.new(conversations: [], page_count: 1)
        end
        AdminLog.create(
          action: 'Resolvers::Admin::Conversations',
          params: { filter: filter, page: page },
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
            convos.where(
              code: [::Conversation::SUPPORT_CODE, ::Conversation::LOCKED_CODE]
            )
          end

        convos =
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

        return(
          OpenStruct.new(
            conversations: convos.paginate(page: page, per_page: PER_PAGE),
            page_count: (convos.count.to_f / PER_PAGE).ceil
          )
        )
      end
    end
  end
end
