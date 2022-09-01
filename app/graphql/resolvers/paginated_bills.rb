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
        ::Bills::FindByAccountIds
          .new(
            user: current_user,
            account_ids:
              account_ids.presence || current_user.accounts.pluck(:id),
            reserve_modes: [reserve_mode]
          )
          .results
          .with_next_outstanding_bill_payment(optional: true)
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
