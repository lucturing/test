module Resolvers
  class PaginatedBillPayments < BaseResolver
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false
    argument :bill_id, ID, required: false
    # TODO: Remove
    argument :include_reserve_list, Boolean, required: false
    argument :historical, Boolean, required: false

    type Types::BillPaymentPaginationType, null: true

    def resolve(
      bill_id:,
      page: 1,
      per_page: 20,
      # TODO: Remove
      include_reserve_list: false,
      historical: true
    )
      return nil unless current_user

      bill_payments =
        ::BillPayment.where(bill_id:)
                     .not_canceled
                     .order(due_date: :desc)

      bill_payments = if historical
                        bill_payments
                          .where
                          .not(id: ::BillPayment.where(bill_id:).for_reserve_list(
                            include_skipped: false, # these should show up in history
                            timezone: current_user.timezone || User::DEFAULT_TIMEZONE
                          ).select(:id))
                          .where.not(id: ::BillPayment.where(bill_id:).incomplete.select(:id))
                      else
                        bill_payments
                      end

      OpenStruct.new(
        page:,
        per_page:,
        bill_payments: bill_payments.paginate(page:, per_page:),
        total: bill_payments.count
      )
    end
  end
end
