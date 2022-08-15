module Resolvers
  class BillReserveIndex < BaseResolver
    type Types::BillReserveIndexType, null: true

    argument :account_id, ID, required: true

    def resolve(account_id:)
      return nil unless current_user

      account =
        current_user
          .accounts
          .includes(:bill_payments, bills: :bill_payments)
          .find_by(id: account_id)

      BillReservePresenter.new(
        account: account,
        timezone: current_user.timezone,
        app_version: current_app_version
      ).to_h
    end

    private
  end
end
