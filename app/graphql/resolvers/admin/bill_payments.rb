module Resolvers
  module Admin
    class BillPayments < BaseResolver
      PER_PAGE = 30
      argument :account_id, ID, required: true

      type Types::AdminBillPaymentsPaginationType, null: true

      def resolve(account_id:, page: 1)
        unless current_admin
          return OpenStruct.new(payments: ::BillPayment.none, page_count: 1)
        end

        payments =
          ::BillPayment.where(account_id: account_id).where(bill_id: nil).order(
            send_date: :desc
          )

        account = Account.find_by(id: account_id)

        transfers =
          Transfer.where(creator_id: [account.user_ids].compact).where(
            context: 'paysomeone'
          )

        OpenStruct.new(
          payments: payments.paginate(page: page, per_page: PER_PAGE),
          page_count: (payments.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
