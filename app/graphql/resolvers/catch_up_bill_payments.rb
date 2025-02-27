module Resolvers
  class CatchUpBillPayments < BaseResolver
    argument :account_id, ID, required: false

    type [Types::BillPaymentType], null: true

    def resolve(account_id:)
      return ::BillPayment.none unless current_user.present?

      account = current_user.accounts.find_by(id: account_id)
      return ::BillPayment.none unless account.present?

      account.bill_payments.for_reserve_target.select do |bp|
        bp.underfunded_breadline?
      end
    end
  end
end
