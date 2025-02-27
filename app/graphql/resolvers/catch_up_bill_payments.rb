module Resolvers
  class CatchUpBillPayments < BaseResolver
    argument :account_id, ID, required: false
    type Types::CatchUpBillPaymentsResponseType, null: true

    def resolve(account_id:)
      return empty_response unless current_user.present?

      account = current_user.accounts.find_by(id: account_id)
      return empty_response unless account.present?

      OpenStruct.new(
        ach_completion_date: nil,
        bill_payments: account.bill_payments.for_reserve_target.select do |bp|
          bp.underfunded_breadline?
        end
      )
    end

    def empty_response
      OpenStruct.new(
        ach_completion_date: nil,
        bill_payments: ::BillPayment.none
      )
    end
  end
end
