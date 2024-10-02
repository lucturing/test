module Transactions
  class BillAssignment
    attr_reader :transaction, :bill

    def initialize(transaction:, bill:)
      @transaction = transaction
      @bill = bill
    end

    def matching_payment
      eligible_bill_payments.first
    end

    def eligible_bill_payments
      bill
        .bill_payments
        .not_skipped
        .not_canceled
        .without_processed_transfer
        .order(
          Arel.sql(
            BillPayment.sanitize_sql_array(
              ['ABS(due_date - ?) ASC', transaction.occurred_at]
            )
          )
        )
    end
  end
end
