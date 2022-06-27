module Resolvers
  class CheckDeposits < BaseResolver
    argument :account_id, ID, required: false
    type [Types::CheckDepositType], null: true

    def resolve(account_id: nil)
      return CheckDeposit.none unless current_user

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          [account_ids].select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      creator_ids = [current_user.id, current_user&.partner&.id].compact
      CheckDeposit
        .where(
          creator_id: creator_ids,
          to_type: 'Account',
          to_id: account_ids_to_query
        )
        .or(
          CheckDeposit.where(
            creator_id: creator_ids,
            to_type: %w[Goal BillReserve],
            to_id: current_user.subaccounts.pluck(:id)
          )
        )
    end
  end
end
