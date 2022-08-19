module Resolvers
  class PaginatedBills < BaseResolver
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false
    argument :account_ids, [ID], required: false
    argument :reserve_mode, String, required: false

    type Types::BillPaginationType, null: true

    def resolve(
      page: 1,
      per_page: 20,
      account_ids: [],
      reserve_mode: ::Bill.reserve_modes[:smart]
    )
      return nil unless current_user

      bills =
        Resolvers::Bills
          .new(object: nil, field: nil, context: { current_user: current_user })
          .resolve(account_ids: account_ids, reserve_mode: reserve_mode)
          .joins(:next_outstanding_bill_payment)
          .order('bill_payments.due_date, bills.created_at')

      OpenStruct.new(
        page: page,
        per_page: per_page,
        bills: bills.paginate(page: page, per_page: per_page),
        total: bills.count
      )
    end
  end
end
