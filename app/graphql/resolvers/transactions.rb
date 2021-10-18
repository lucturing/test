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
             required: false,
             description: 'Keyword to search the name by'
    argument :amount_type,
             String,
             required: false,
             description: 'credit or debit'
    argument :goal_id,
             ID,
             required: false,
             description: 'Goal ID to filter transactions by'
    argument :starting_after_id,
             ID,
             required: false,
             description:
               'For pagination; ID of a transaction to start returning results after in date-descending order'
    argument :per_page,
             Integer,
             required: false,
             description:
               'Number of results to return per request. Leave blank to obtain all results'
    argument :filter,
             String,
             required: false,
             description: 'Filter for checking, goal, or all'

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

      account =
        begin
          if args[:account_id].present?
            current_user.accounts.find(args[:account_id])
          else
            nil
          end
        rescue ActiveRecord::RecordNotFound
          return Tran.none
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

      trans = trans.where(account: account) if account.present?

      filter = args[:filter] || 'checking'
      if args[:goal_id] && current_user.goals.where(id: args[:goal_id]).exists?
        filter = 'goal'
      end

      if filter == 'goal'
        trans = trans.where(goal_id: args[:goal_id])
      elsif filter == 'checking'
        # Dont include book transactions from ATS to a goal
        # Dont include subaccount disbursements
        non_checking_trans_ids =
          trans.where(code: 'book').where.not(goal_id: nil).pluck(:id)
        trans =
          trans
            .where.not(id: non_checking_trans_ids)
            .where.not(code: 'subaccount_disbursement')
      else
        trans
      end

      if args.key? :per_page
        id = args.fetch(:starting_after_id, nil)
        last_tx = Tran.select(:display_date, :created_at).find_by(id: id)

        if id.present? && last_tx.present?
          query = <<~SQL
            display_date = ? AND created_at < ? 
            OR display_date < ? 
          SQL

          trans =
            trans
              .where(
                query,
                last_tx.display_date,
                last_tx.created_at,
                last_tx.display_date
              )
              .limit(args[:per_page])
        else
          trans = trans.limit(args[:per_page])
        end
      end

      trans =
        if args[:amount_type] == 'credit'
          trans.credit
        elsif args[:amount_type] == 'debit'
          trans.debit
        else
          trans
        end.order(display_date: :desc, created_at: :desc)

      ::Transactions::Index.new(user: current_user).present(base_query: trans)
    end
  end
end
