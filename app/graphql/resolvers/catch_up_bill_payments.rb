module Resolvers
  class CatchUpBillPayments < BaseResolver
    argument :account_id, ID, required: false
    argument :process_on, GraphQL::Types::ISO8601Date, required: false
    argument :service, String, required: false
    type Types::CatchUpBillPaymentsResponseType, null: true

    def resolve(account_id:, process_on: nil, service: nil)
      return empty_response unless current_user.present?

      account = current_user.accounts.find_by(id: account_id)
      return empty_response unless account.present?

      OpenStruct.new(
        ach_completion_date: ::Transfers::Estimators::IncomingAch.new(
          process_on: process_on || Date.current,
          service: service || ::Transfer::DEFAULT_SERVICE
        ).completion_date,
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
