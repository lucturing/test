module Resolvers
  module Admin
    class BillPayments < BaseResolver
      PER_PAGE = 20
      argument :account_id, ID, required: true
      argument :page, Integer, required: false

      type Types::AdminBillPaymentsPaginationType, null: true

      def resolve(account_id:, page: 1)
        unless current_admin
          return OpenStruct.new(payments: nil, transfers: nil, page_count: 1)
        end

        account = ::Account.find(account_id)

        unless account
          return OpenStruct.new(payments: nil, transfers: nil, page_count: 1)
        end

        payments =
          ::BillPayment.where(account_id: account_id).where(bill_id: nil).order(
            send_date: :desc
          )

        transfers =
          ::Transfer.where(creator_id: [account.user_ids].compact).where(
            context: 'paysomeone'
          ).order(process_at: :desc)

        OpenStruct.new(
          payments: payments.paginate(page: page, per_page: PER_PAGE),
          transfers: transfers.paginate(page: page, per_page: PER_PAGE),
          page_count:
            ((payments.count.to_f + transfers.count.to_f) / PER_PAGE).ceil
        )
      end
    end
  end
end
