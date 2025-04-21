module Mutations
  module Admin
    class ReenrichTransactions < BaseMutation
      description 'Re-enrich a range of transactions for an account. This runs post-enrichment operations too (VIP checking)'

      argument :start_date,
               GraphQL::Types::ISO8601Date,
               required: false,
               description:
                 'Start date (uses beginning of day in UTC )'
      argument :end_date,
               GraphQL::Types::ISO8601Date,
               required: false,
               description:
                 'End date (uses end of day in UTC)'

      argument :account_id,
               ID,
               required: true,
               description: 'The ID to re-enrich against'

      field :ok, Boolean, null: false
      field :errors, [Types::ErrorType], null: true

      def resolve(
        account_id:,
        start_date: 1.month.ago.beginning_of_month.to_date,
        end_date: Time.current.to_date
      )
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = Account.find(account_id)
        Transactions::Enricher.new(
          account:,
          transactions: account.trans.where(
            occurred_at: start_date.beginning_of_day..end_date.end_of_day
          ).real
        ).process

        if start_date.beginning_of_day.before?(Time.current.beginning_of_month)
          # check last month VIP also in case new DDs were
          # detected from enriching last month.

          # disabled for shutdown
          # Tiers::Vip.new(
          #   account:,
          #   affected_month: 1.month.ago.month,
          #   affected_year: 1.month.ago.year
          # ).enable_if_qualifies
        end

        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
