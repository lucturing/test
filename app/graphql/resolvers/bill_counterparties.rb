module Resolvers
  class BillCounterparties < BaseResolver
    type [Types::BillCounterpartyType], null: true

    argument :account_id, ID, required: false

    def resolve(account_id: nil)
      return nil unless current_user

      if account_id
        return nil unless current_user.accounts.where(id: account_id).exists?
        BillCounterparty.where(account_id: account_id)
      else
        BillCounterparty.where(account_id: current_user.accounts.pluck(:id))
      end
    end
  end
end
