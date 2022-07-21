module Resolvers
  class Bills < BaseResolver
    argument :account_ids, [ID], required: false
    argument :reserve_mode, String, required: false
    type [Types::BillType], null: true

    def resolve(account_ids: [], reserve_mode: ::Bill.reserve_modes[:smart])
      return ::Bill.none unless current_user

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          account_ids.select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      ::Bill.where(account_id: account_ids_to_query, reserve_mode: reserve_mode)
        .not_deleted
    end
  end
end
