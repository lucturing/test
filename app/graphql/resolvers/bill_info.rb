module Resolvers
  class BillInfo < BaseResolver
    argument :account_id, ID, required: false

    type Types::BillInfoType, null: true

    def resolve(account_id: nil)
      return nil unless current_user
      if account_id
        current_user.accounts.find_by(id: account_id)&.bill_info
      else
        current_user.main_account.bill_info
      end
    end
  end
end
