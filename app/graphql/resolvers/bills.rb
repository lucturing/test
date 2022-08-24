module Resolvers
  class Bills < BaseResolver
    argument :account_ids, [ID], required: false
    argument :reserve_mode, String, required: false
    type [Types::BillType], null: true

    def resolve(account_ids: [], reserve_mode: ::Bill.reserve_modes[:smart])
      return ::Bill.none unless current_user

      ::Bills::FindByAccountIds.new(
        user: current_user,
        account_ids: account_ids.presence || current_user.accounts.pluck(:id),
        reserve_modes: [reserve_mode]
      ).results
    end
  end
end
