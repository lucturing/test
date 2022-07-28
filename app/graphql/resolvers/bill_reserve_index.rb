module Resolvers
  class BillReserveIndex < BaseResolver
    type Types::BillReserveIndexType, null: true

    argument :account_id, ID, required: true

    def resolve(account_id:)
      return nil unless current_user

      account =
        current_user
          .accounts
          .includes(:bill_payments, bills: :next_bill_payment_in_window)
          .find_by(id: account_id)

      BillReservePresenter.new(account: account).to_h
    end

    private
  end
end
