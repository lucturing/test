module Resolvers
  class Transactions < BaseResolver
    argument :account_id, ID, required: false
    argument :from, String, required: false
    argument :to, String, required: false
    argument :status, Types::Enum::TransStatus, required: false
    argument :ownership,
             String,
             required: false,
             description: 'The ownership of the transactions to filter by'
    argument :search,
             String,
             required: false, description: 'Keyword to search the name by'
    argument :amount_type,
             String,
             required: false, description: 'credit or debit'
    argument :goal_id,
             ID,
             required: false, description: 'Goal ID to filter transactions by'
    argument :filter,
             String,
             required: false, description: 'Filter for checking, goal, or all'

    type [Types::TransactionType], null: true

    def resolve(**args)
      return Tran.none unless current_user
      f =
        if args[:from]
          begin
            DateTime.parse(args[:from]).beginning_of_day
          rescue StandardError
            nil
          end
        else
          nil
        end

      t =
        if args[:to]
          begin
            DateTime.parse(args[:to]).end_of_day
          rescue StandardError
            nil
          end
        else
          nil
        end

      trans =
        ::Transactions::FilteredQuery.new(
          user: current_user,
          from: f,
          to: t,
          status: (args[:status] || :all),
          ownership: (args[:ownership] || :all),
          search: args[:search]
        ).transactions.where(prediction_item_id: nil)

      filter = args[:filter] || 'checking'
      if args[:goal_id] && current_user.goals.where(id: args[:goal_id]).exists?
        filter = 'goal'
      end

      if filter == 'goal'
        trans = trans.where(goal_id: args[:goal_id])
      elsif filter == 'checking'
        # checking only
        non_checking_trans_ids =
          trans.where(code: 'book').where.not(goal_id: nil).pluck(:id)
        trans = trans.where.not(id: non_checking_trans_ids)
      else
        trans
      end

      trans =
        if args[:amount_type] == 'credit'
          trans.credit
        elsif args[:amount_type] == 'debit'
          trans.debit
        else
          trans
        end.order(display_date: :desc)

      ::Transactions::Index.new(user: current_user).present(base_query: trans)
    end
  end
end
