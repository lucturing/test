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
              total_conversations: convos.count
            )
          )
        end

        convos = ::Conversation.where(helpdesk: true)

        support_convos =
          convos.where(
            code: [::Conversation::SUPPORT_CODE, ::Conversation::LOCKED_CODE]
          )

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
          elsif filter == 'brett' || filter == 'aditi' || filter == 'alex'
            admin_id = ::Admin.find_by(first_name: filter.capitalize).id
            convos = ::Conversation.where(assigned_admin_id: admin_id)
          else
            convos
          end

        convos =
          if sub_filter.present? && sub_filter != 'all'
            if sub_filter.include?('escalated')
              convos
                .where(status: ['escalated fraud', 'escalated triage'])
                .order(created_at: :asc)
            elsif sub_filter == 'waiting on cx'
              convos.where(status: sub_filter).order(created_at: :asc)
            else
              convos.where(status: sub_filter)
            end
          else
            convos
          end

        if search.present?
          if search.include?('user:')
            criteria = search.gsub(/user: ?/, '')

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

            convos =
              convos
                .joins(:user_conversations)
                .where(user_conversations: { user_id: user_ids })
          elsif search.include?('conversation:')
            criteria =
              search.gsub('conversation: ', '').gsub('conversation:', '')
            convos =
              convos.where(
                'subject ilike ? OR label ilike ? OR sublabel ilike ?',
                "%#{criteria}%",
                "%#{criteria}%",
                "%#{criteria}%"
              )
          end
        end

        if sub_filter.present? && sub_filter == 'unread'
          convos = convos.order(created_at: :asc)
        end

        if (filter == 'open' || filter == 'all') && sub_filter == nil
          convos = convos.order(created_at: :desc)
        end

        convos_to_render = convos.paginate(page: page, per_page: PER_PAGE)

        return(
          OpenStruct.new(
            conversations: convos_to_render,
            page_count: (convos_to_render.count.to_f / PER_PAGE).ceil,
            total_conversations: convos_to_render.count
          )
        )
      end

      def empty_response
        OpenStruct.new(
          conversations: ::Conversation.none,
          page_count: 1,
          total_conversations: 0
        )
      end
    end
  end
end
