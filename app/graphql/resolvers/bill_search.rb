module Resolvers
  class BillSearch < BaseResolver
    argument :account_ids, [ID], required: false
    type [Types::BillType], null: true

    argument :search, String, required: true

    def resolve(search:, account_ids: [])
      return ::Bill.none unless current_user
      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          account_ids.select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end

      bcps_ids =
        ::BillCounterparty.where(account_id: account_ids_to_query).where(
          'name ilike ?',
          "%#{search}%"
        ).pluck(:id)
      ::Bill.where(
        account_id: account_ids_to_query, bill_counterparty_id: bcps_ids
      ).or(
        ::Bill.where(account_id: account_ids_to_query).where(
          'name ilike ?',
          "%#{search}%"
        )
      )
    end
  end
end
