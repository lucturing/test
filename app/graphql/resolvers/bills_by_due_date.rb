module Resolvers
  class BillsByDueDate < BaseResolver
    type [Types::BillAndBillPaymentType], null: true

    argument :account_id, ID, required: true
    argument :due_date, GraphQL::Types::ISO8601Date, required: true
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    self::BillAndPayment = Struct.new(:bill, :bill_payment)

    attr_reader :account, :due_date

    def resolve(account_id:, due_date:, page: 1, per_page: 3)
      return nil unless current_user

      @due_date = due_date
      @account =
        current_user
          .accounts
          .includes(:bill_payments, bills: :bill_payments)
          .find_by(id: account_id)
      items
    end

    private

    def items
      bill_payments.map { |bp| BillAndPayment.new(bp.bill, bp) } +
        scheduled_bills.map do |bill|
          BillAndPayment.new(
            bill,
            OpenStruct.new(
              id: nil,
              due_date: due_date,
              amount_in_cents: bill.amount_in_cents,
              reserved_in_cents:
                if bill.smart_reserve?
                  0
                else
                  bill.bill_reserve&.balance_in_cents || 0
                end,
              underfunded?: false,
              status: 'not_yet_created'
            )
          )
        end
    end

    def bill_payments
      @bill_payments ||=
        ::BillPayment
          .joins(:bill)
          .not_canceled
          .where(
            account: account,
            due_date: due_date,
            bill: {
              deleted_at: nil
            }
          )
    end

    def scheduled_bills
      @scheduled_bills ||=
        ::Bill
          .not_deleted
          .where(account: account)
          .where.not(id: bill_payments.select(:bill_id))
          .where('cached_schedule ? :due_date', due_date: due_date)
    end
  end
end
