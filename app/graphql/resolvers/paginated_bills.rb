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

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          account_ids.select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      bills =
        ::Bill
          .where(account_id: account_ids_to_query, reserve_mode: reserve_mode)
          .not_deleted
          .paginate(page: page, per_page: per_page)

      OpenStruct.new(
        page: page,
        per_page: per_page,
        bills: bills,
        total: bills.count
      )
    end
  end
end
