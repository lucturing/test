module Resolvers
  module Admin
    class Goals < BaseResolver
      PER_PAGE = 20
      type Types::AdminGoalsPaginationType, null: true
      argument :account_id, ID, required: true
      argument :page, Integer, required: false
      argument :filter, Types::Enum::GoalFilterType, required: false

      def resolve(account_id:, page: 1, filter: 'all')
        unless current_admin
          return OpenStruct.new(goals: ::Goal.none, page_count: 1)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::Goals',
          params: {
            account_id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = ::Account.find(account_id)

        all_goals = account.goals

        goals =
          if filter == 'active'
            all_goals.active
          elsif filter == 'hard'
            all_goals.archived
          elsif filter == 'soft'
            all_goals.soft_archived
          else
            all_goals
          end

        OpenStruct.new(
          goals:
            goals
              .order(created_at: :desc)
              .paginate(page: page, per_page: PER_PAGE),
          page_count: (account.goals.count.to_f / PER_PAGE).ceil,
          total_goals: account.goals.count,
          goals_per_filter: goals.count
        )
      end
    end
  end
end
