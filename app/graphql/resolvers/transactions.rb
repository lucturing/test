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
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the owner of the transactions to filter by'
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
             description: '[DEPRECATED] Goal ID to filter transactions by'
    argument :subaccount_id,
             ID,
             required: false,
             description: 'Subaccount ID to filter transactions by'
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
             description: 'Filter for checking, subaccount, or all'
    argument :include_all_pendings,
             Boolean,
             required: false,
             description: 'Should this include all pendings as priority?'
    argument :bill_id, ID, required: false, description: 'deprecated'
    argument :card_id,
             ID,
             required: false,
             description: 'Card ID to filter transactions by'
    argument :category_id,
             ID,
             required: false,
             description: 'Category ID to filter transactions by'
    argument :min_amount_in_cents,
             Integer,
             required: false,
             description: 'Minimum amount in cents to limit transactions by'
    argument :max_amount_in_cents,
             Integer,
             required: false,
             description: 'Maximum amount in cents to limit transactions by'
    argument :method,
             Types::Enum::TransactionViaMethodType,
             as: :via_method,
             required: false,
             description:
               'Method of transaction (e.g. "ach", "card", "wire", "check", "mobile check deposit", "zeta pay")'
    argument :has_notes, Boolean, required: false,
                                  description: 'If the results are filtered by trans with notes.'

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
        end

      t =
        if args[:to]
          begin
            DateTime.parse(args[:to]).end_of_day
          rescue StandardError
            nil
          end
        end

      account =
        begin
          if args[:account_id].present?
            current_user.accounts.find(args[:account_id])
          end
        rescue ActiveRecord::RecordNotFound
          return Tran.none
        end

      filter = args[:filter] || 'checking'

      subaccount_id = args[:goal_id] || args[:subaccount_id]
      if subaccount_id &&
         current_user.subaccounts.where(id: subaccount_id).exists?
        filter = 'subaccount'
      elsif args[:bill_id] && current_user.bills.exists?(id: args[:bill_id])
        filter = 'bill'
      end

      trans =
        ::Transactions::FilteredQuery.new(
          user: current_user,
          from: f,
          to: t,
          status: args[:status] || :all,
          owner_id: args[:owner_id],
          ownership: args[:ownership] || :all,
          search: args[:search],
          context: filter == 'checking' ? filter : nil,
          card_id: args[:card_id],
          category_id: args[:category_id],
          via_method: args[:via_method],
          min_amount_in_cents: args[:min_amount_in_cents],
          max_amount_in_cents: args[:max_amount_in_cents],
          amount_type: args[:amount_type]
        ).transactions

      trans = trans.where(account:) if account.present?

      trans = trans.where(subaccount_id:) if filter ==
                                             'subaccount'
      if filter == 'bill'
        bill = current_user.bills.find_by(id: args[:bill_id])
        if bill
          trans =
            trans.where(bill_payment: ::BillPayment.where(bill_id: bill.id))
        end
      end

      trans =
        if args[:amount_type] == 'credit'
          trans.credit
        elsif args[:amount_type] == 'debit'
          trans.debit
        else
          trans
        end.order('trans.display_date DESC, trans.created_at DESC')

      # true, false or nil
      unless args[:has_notes].nil?
        trans = if args[:has_notes]
                  trans.where(has_notes: true)

                else
                  trans.where(has_notes: false)
                end
      end

      if args.key? :per_page
        id = args.fetch(:starting_after_id, nil)
        last_tx = Tran.select(:display_date, :created_at).find_by(id:)

        if id.present? && last_tx.present?
          query = <<~SQL
            trans.display_date = ? AND trans.created_at < ?
            OR trans.display_date < ?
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

      ::Transactions::Index.new(
        user: current_user,
        base_query: trans.data_processed,
        rollup: filter == 'checking',
        rollup_for_account: account
      ).present
    end
  end
end
