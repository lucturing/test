module Resolvers
  module Admin
    class Conversations < BaseResolver
      PER_PAGE = 20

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
        return empty_response unless current_admin

        if user_id.present?
          user = ::User.find_by(id: user_id)

          return empty_response unless user.present?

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
          if sub_filter.include?('escalated')
            convos = convos.escalated_fraud + convos.escalated_triage
          else
            convos = convos.where(status: sub_filter)
          end
        end

        convos_to_render =
          if sub_filter == 'unread' || sub_filter == 'waiting on cx' ||
               sub_filter.include?('escalated')
            ::Conversation.where(id: convos.pluck(:id)).order(created_at: :asc)
          else
            ::Conversation.where(id: convos.pluck(:id)).order(updated_at: :desc)
          end

        if search.present?
          if search.include?('user:')
            criteria = search.gsub('user: ', '').gsub('user:', '')

            return empty_response unless criteria.present?

            user_ids =
              PfmUser
                .where(
                  'first_name ilike ? OR last_name ilike ? OR email ilike ?',
                  "%#{criteria}%",
                  "%#{criteria}%",
                  "%#{criteria}%"
                )
                .map(&:user)
                .compact
                .map(&:id)

            return empty_response if user_ids.empty?

            convos_to_render =
              convos_to_render
                .joins(:user_conversations)
                .where(user_conversations: { user_id: user_ids })
          elsif search.include?('conversation:')
            criteria =
              search.gsub('conversation: ', '').gsub('conversation:', '')
            convos_to_render =
              convos_to_render.where(
                'subject ilike ? OR label ilike ? OR sublabel ilike ?',
                "%#{criteria}%",
                "%#{criteria}%",
                "%#{criteria}%"
              )
          end
        end

        convos_to_render =
          convos_to_render.paginate(page: page, per_page: PER_PAGE)

        return(
          OpenStruct.new(
            conversations: convos_to_render,
            page_count: (convos_to_render.count.to_f / PER_PAGE).ceil,
            total_conversations: convos_to_render.count,
            unread_conversations: unread_convo_count,
            in_progress_conversations: in_progress_convo_count,
            waiting_on_cx: waiting_on_cx_count
          )
        )
      end

      def empty_response
        OpenStruct.new(
          conversations: ::Conversation.none,
          total_conversations: 0,
          page_count: 1,
          unread_conversations: 0,
          in_progress_conversations: 0,
          waiting_on_cx: 0
        )
      end
    end
  end
end
