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
        account:,
        timezone: current_user.timezone,
        app_version: current_app_version,
        include_paychecks: should_include_paychecks?
      ).to_h
    end

    private

    def should_include_paychecks?
      ::Users::AppVersionGate.new(
        required_version: Users::AppVersionGate::PAYCHECKS_ON_BILL_CALENDAR_REQUIRED_VERSION,
        user_version: current_app_version
      ).access_permitted?
    end
  end
end
