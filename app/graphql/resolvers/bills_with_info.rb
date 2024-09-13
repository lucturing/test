module Resolvers
  class BillsWithInfo < BaseResolver
    argument :filter,
             String,
             required: false,
             description: 'Any filters were applying - defaults to `upcoming`'
    argument :account_ids, [ID], required: false

    type [Types::BillType], null: true

    def resolve(filter: 'upcoming', account_ids: [])
      return ::Bill.none unless current_user

      user_account_ids = current_user.accounts.pluck(:id)
      account_ids_to_query =
        if account_ids.present?
          account_ids.select { |id| id.to_i.in?(user_account_ids) }
        else
          user_account_ids
        end
      accounts = ::Account.where(id: account_ids_to_query)
      base = ::Bill.where(account: accounts).not_deleted
      bills = base

      return ::Bill.none unless accounts.present?

      if filter == 'upcoming'
        bills =
          ::Bill
          .where(account_id: account_ids_to_query)
          .joins(:bill_payments)
          .merge(
            ::BillPayment.for_reserve_list(
              include_skipped: app_version_supports_skipped_bills?,
              timezone: current_user.timezone || User::DEFAULT_TIMEZONE
            )
          )
          .distinct(:id)
      end

      existing_ids = bills.pluck(:id)
      bills = bills.to_a

      base
        .joins(:bill_payments)
        .where(bill_payments: { status: ::BillPayment::ERROR_STATUS })
        .distinct(:id)
        .map { |bill| bills << bill unless existing_ids.include?(bill.id) }

      bills
    end

    private

    def app_version_supports_skipped_bills?
      @app_version_supports_skipped_bills ||=
        Users::AppVersionGate.new(
          required_version: app_version_with_skip_support,
          user_version: current_app_version,
          max_version: app_version_with_bill_payment_history
        ).access_permitted?
    end

    def app_version_with_bill_payment_history
      @app_version_with_bill_payment_history ||=
        ENV.fetch('APP_VERSION_WITH_BILL_PAYMENT_HISTORY', '7.8.9')
    end

    def app_version_with_skip_support
      @app_version_with_skip_support ||=
        ENV.fetch('APP_VERSION_WITH_SKIP_SUPPORT', '4.1.5')
    end
  end
end
