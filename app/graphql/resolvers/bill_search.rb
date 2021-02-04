module Resolvers
  class BillSearch < BaseResolver
    type [Types::BillType], null: true

    argument :search, String, required: true

    def resolve(search:)
      return ::Bill.none unless current_user
      account_ids = current_user.accounts.map(&:id)
      bcps_ids =
        ::BillCounterparty.where(account_id: account_ids).where(
          'name ilike ?',
          "%#{search}%"
        ).pluck(:id)
      ::Bill.where(account_id: account_ids, bill_counterparty_id: bcps_ids).or(
        ::Bill.where(account_id: account_ids).where(
          'name ilike ?',
          "%#{search}%"
        )
      )
    end
  end
end
