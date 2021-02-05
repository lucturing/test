module Resolvers
  module Admin
    class Conversations < BaseResolver
      PER_PAGE = 50

      argument :filter, String, required: false
      argument :sub_filter, String, required: false
      argument :page, Integer, required: false
      argument :user_id,
               ID,
               required: false,
               description: 'If you want conversations for a specific user'
      type Types::AdminConversationsPaginationType, null: true

      def resolve(filter: 'open', sub_filter: nil, page: 1, user_id: nil)
        unless current_admin
          return OpenStruct.new(conversations: [], page_count: 1)
        end
        # AdminLog.create(
        #   action: 'Resolvers::Admin::Conversations',
        #   params: {
        #     filter: filter, sub_filter: sub_filter, page: page, user_id: user_id
        #   },
        #   admin: current_admin,
        #   ip_address: context.dig(:log_params, :ip_address),
        #   browser: context.dig(:log_params, :browser)
        # )

        if user_id
          user = ::User.find_by(id: user_id)
          return(
            OpenStruct.new(
              conversations:
                user.conversations.where(
                  code: [
                    ::Conversation::SUPPORT_CODE,
                    ::Conversation::LOCKED_CODE
                  ]
                ),
              page_count: 1
            )
          )
        end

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
          elsif filter == 'product raised'
            convos.where(product_raised: true)
          elsif filter == 'all' || filter == 'non support'
            convos
          else
            convos.where(helpdesk_status: filter)
          end

        convos = convos.where(status: sub_filter) if sub_filter.present?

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
