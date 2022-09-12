module Resolvers
  class Bills < BaseResolver
    FLEX_APP_VERSION = '4.4.0'
    argument :account_ids, [ID], required: false
    argument :reserve_mode, String, required: false
    type [Types::BillType], null: true

    attr_reader :account_ids, :reserve_mode

    def resolve(account_ids: [], reserve_mode: nil)
      return ::Bill.none unless current_user
      @account_ids = account_ids
      @reserve_mode = reserve_mode

      ::Bills::FindByAccountIds.new(
        user: current_user,
        account_ids: account_ids.presence || current_user.accounts.pluck(:id),
        reserve_modes: reserve_modes
      ).results
    end

    def reserve_modes
      [reserve_mode].compact.presence || default_reserve_modes
    end

    def default_reserve_modes
      if app_supports_flex?
        ::Bill.reserve_modes.values
      else
        [::Bill.reserve_modes[:smart]]
      end
    end

    def app_supports_flex?
      Users::AppVersionGate.new(
        required_version: FLEX_APP_VERSION,
        user_version: current_app_version
      ).access_permitted?
    end
  end
end
