module Resolvers
  class BillPayments < BaseResolver
    type [Types::BillPaymentType], null: true

    def resolve
      return nil unless current_user

      BillPayment.where(account_id: current_user.accounts.pluck(:id))
    end
  end
end
