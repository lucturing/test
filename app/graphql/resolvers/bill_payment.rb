module Resolvers
  class BillPayment < BaseResolver
    argument :id, ID, required: true

    type Types::BillPaymentType, null: true

    def resolve(id:)
      return nil unless current_user

      ::BillPayment.find_by(
        id: id, account_id: current_user.accounts.pluck(:id)
      )
    end
  end
end
