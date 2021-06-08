module Resolvers
  class BillInfo < BaseResolver
    type Types::BillInfoType, null: true
    argument :account_id, ID, required: false

    def resolve(account_id: nil)
      return nil unless current_user

      # Once refactor is done to migrate bill info to the account and not the relationship
      # update this query.
      if account_id
        return nil unless current_user.accounts.where(id: account_id).exists?
        current_user.relationships.active.last&.bill_info
      else
        current_user.relationships.active.last&.bill_info
      end
    end
  end
end
