module Resolvers
  module Admin
    class Conversations < BaseResolver
      PER_PAGE = 15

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
          return(
            OpenStruct.new(
              conversations: [], page_count: 1, unread_conversations: 0
            )
          )
        end

        if user_id
          user = ::User.find_by(id: user_id)
          convos =
            user.conversations.where(
              code: [
                ::Conversation::SUPPORT_CODE,
                ::Conversation::LOCKED_CODE,
                ::Conversation::PRODUCT_CODE
              ]
            )
          return(
            OpenStruct.new(
              conversations: convos,
              page_count: 1,
              unread_conversations: convos.where(status: 'unread').count,
              in_progress_conversations:
                convos.where(status: 'in progress unread')
            )
          )
        end

        convos = ::Conversation.where(helpdesk: true)

        support_convos =
          convos.where(
            code: [::Conversation::SUPPORT_CODE, ::Conversation::LOCKED_CODE]
          )

        unread_convo_count = support_convos.where(status: 'unread').count
        in_progress_convo_count =
          support_convos.where(status: 'in progress unread').count

        convos =
          if filter == 'non support'
            convos.where(code: ::Conversation::PRODUCT_CODE)
          else
            support_convos
          end

        convos =
          if filter == 'mine'
            convos.where(assigned_admin_id: current_admin.id)
          elsif filter == 'product raised'
            convos.where(product_raised: true)
          else
            convos
          end

        if sub_filter.present? && sub_filter != 'all'
          convos = convos.where(status: sub_filter)
        end

        convos_to_render =
          ::Conversation.where(id: convos.pluck(:id)).order(updated_at: :desc)
            .paginate(page: page, per_page: PER_PAGE)

        return(
          OpenStruct.new(
            conversations: convos_to_render,
            page_count: (convos.count.to_f / PER_PAGE).ceil,
            unread_conversations: unread_convo_count,
            in_progress_conversations: in_progress_convo_count
          )
        )
      end
    end
  end
end
