module Resolvers
  class PaySomeone < BaseResolver
    ZETA_PAY_APP_VERSION = ENV.fetch('ZETA_PAY_APP_VERSION', '6.1.0')

    type [Types::Union::PaySomeoneType], null: true

    argument :filter,
             String,
             required: false,
             description: 'The filtering of upcoming, pending, vs historical'
    argument :account_id, ID, required: false

    def resolve(filter: 'upcoming', account_id: nil)
      return nil unless current_user
      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end

      include_zeta_pay =
        Users::AppVersionGate.new(
          required_version: ZETA_PAY_APP_VERSION,
          user_version: current_app_version
        ).access_permitted?

      ::PaySomeone::Query.new(
        user: current_user,
        account: account,
        filter: filter,
        include_zeta_pay: include_zeta_pay
      ).results
    end
  end
end
