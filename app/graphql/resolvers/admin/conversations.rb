module Resolvers
  module Admin
    class Conversations < BaseResolver
      PER_PAGE = 30

      argument :filter, String, required: false
      argument :sub_filter, String, required: false
      argument :page, Integer, required: false
      argument :user_id,
               ID,
               required: false,
               description: 'If you want conversations for a specific user'
      argument :search, String, required: false

      type Types::AdminConversationsPaginationType, null: true

      def resolve(
        filter: 'open',
        sub_filter: nil,
        page: 1,
        user_id: nil,
        search: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              conversations: [],
              page_count: 1,
              unread_conversations: 0,
              in_progress_conversations: 0,
              waiting_on_cx: 0
            )
          )
        end

        if user_id.present?
          user = ::User.find_by(id: user_id)

          unless user.present?
            return(
              OpenStruct.new(
                conversations: [],
                page_count: 1,
                unread_conversations: 0,
                in_progress_conversations: 0,
                waiting_on_cx: 0
              )
            )
          end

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
              unread_conversations: convos.unread.count,
              in_progress_conversations: convos.in_progress_unread.count,
              waiting_on_cx: convos.waiting_on_cx.count
            )
          )
        end

        # if search.present?
        #   search_param = "%#{search}%"

        #   pfm_user_ids =
        #     PfmUser
        #       .where(
        #         'email ILIKE ? OR first_name ILIKE ? or last_name ILIKE ?',
        #         search_param,
        #         search_param,
        #         search_param
        #       )
        #       .pluck(:id)

        #   return empty_response unless pfm_user_ids.count > 0

        #   user_ids =
        #     Profile
        #       .where('legal_first_name ILIKE ?', search_param)
        #       .pluck(:user_id)

        #   users =
        #     ::User
        #       .where(pfm_user_id: pfm_user_ids)
        #       .or(::User.where(id: user_ids))

        #   return empty_response unless users.present?

        #   convos = users.map { |u| u.conversations }

        #   return(
        #     OpenStruct.new(
        #       conversations: convos,
        #       page_count: 1,
        #       unread_conversations: convos.unread.count,
        #       in_progress_conversations: convos.in_progress_unread.count,
        #       waiting_on_cx: convos.waiting_on_cx.count
        #     )
        #   )
        # end

        convos = ::Conversation.where(helpdesk: true)

        support_convos =
          convos.where(
            code: [::Conversation::SUPPORT_CODE, ::Conversation::LOCKED_CODE]
          )

        unread_convo_count = support_convos.unread.count
        in_progress_convo_count = support_convos.in_progress_unread.count
        waiting_on_cx_count = convos.waiting_on_cx.count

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
          ::Conversation
            .where(id: convos.pluck(:id))
            .order(updated_at: :desc)
            .paginate(page: page, per_page: PER_PAGE)

        return(
          OpenStruct.new(
            conversations: convos_to_render,
            page_count: (convos.count.to_f / PER_PAGE).ceil,
            unread_conversations: unread_convo_count,
            in_progress_conversations: in_progress_convo_count,
            waiting_on_cx: waiting_on_cx_count
          )
        )
      end

      def empty_response
        OpenStruct.new(
          ::Conversation.none,
          page_count: 1,
          unread_conversations: 0,
          in_progress_conversations: 0,
          waiting_on_cx: 0
        )
      end
    end
  end
end
