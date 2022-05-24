module Resolvers
  module Admin
    class Transactions < BaseResolver
      PER_PAGE = 50
      argument :account_id, ID, required: true
      argument :from, String, required: false
      argument :to, String, required: false
      argument :page, Integer, required: false

      argument :search,
               String,
               required: false,
               description: 'Keyword to search the name by'

      argument :goal_id,
               ID,
               required: false,
               description: 'Goal ID to filter transactions by'

      argument :card_id,
               ID,
               required: false,
               description: 'Card ID to filter transactions by'

      argument :transaction_ids,
               [ID],
               required: false,
               description: 'Transaction IDs to filter by'

      type Types::AdminTransactionsPaginationType, null: true

      def resolve(**args)
        return Tran.none unless current_admin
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

        account = ::Account.find_by(id: args[:account_id])

        unless account
          return OpenStruct.new(transactions: ::Tran.none, page_count: 0)
        end

        AdminLog.create(
          action: 'Resolvers::Admin::Transactions',
          params: args,
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        trans =
          ::Transactions::FilteredQuery.new(
            user: account.users.first,
            from: f,
            to: t,
            status: :all,
            ownership: :all,
            search: args[:search]
          ).transactions

        trans = trans.where(account: account) if account.present?

        if args[:transaction_ids].present?
          trans = trans.where(id: args[:transaction_ids])

          unless trans
            return OpenStruct.new(transactions: ::Tran.none, page_count: 1)
          end

          return(
            OpenStruct.new(
              transactions:
                trans
                  .order(display_date: :desc)
                  .paginate(page: args[:page] || 1, per_page: PER_PAGE),
              page_count: (trans.count.to_f / PER_PAGE).ceil
            )
          )
        end

        if args[:card_id].present?
          trans = trans.where(card_id: args[:card_id])

          return(
            OpenStruct.new(
              transactions:
                trans
                  .order(display_date: :desc)
                  .paginate(page: args[:page] || 1, per_page: PER_PAGE),
              page_count: (trans.count.to_f / PER_PAGE).ceil
            )
          )
        end

        filter = 'checking'
        if args[:goal_id] &&
             current_user.goals.where(id: args[:goal_id]).exists?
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

        OpenStruct.new(
          transactions:
            trans
              .order(display_date: :desc)
              .paginate(page: args[:page] || 1, per_page: PER_PAGE),
          page_count: (trans.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
