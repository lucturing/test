module Resolvers
  class Transactions < BaseResolver
    argument :account_id, ID, required: false
    argument :from, String, required: false
    argument :to, String, required: false
    argument :status, Types::Enum::TransStatus, required: false
    argument :ownership,
             Types::Enum::TransOwnershipType,
             required: false,
             description: 'The ownership of the transactions to filter by'
    argument :search,
             String,
             required: false, description: 'Keyword to search the name by'
    argument :amount_type,
             Types::Enum::AmountType,
             required: false, description: 'credit or debit'
    argument :goal_id,
             ID,
             required: false, description: 'Goal ID to filter transactions by'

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
        ).transactions

      if args[:goal_id] && current_user.goals.where(id: args[:goal_id]).exists?
        trans = trans.where(goal_id: args[:goal_id])
      end

      if args[:amount_type] == 'credit'
        trans.credit
      elsif args[:amount_type] == 'debit'
        trans.debit
      else
        trans
      end.order(occurred_at: :desc)
    end
  end
end
