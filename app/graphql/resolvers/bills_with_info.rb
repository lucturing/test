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

      bill_infos = accounts.map(&:bill_info)

      existing_ids = bills.pluck(:id)
      bills = bills.to_a

      base
        .joins(:bill_payments)
        .where(bill_payments: { status: ::BillPayment::ERROR_STATUS })
        .distinct(:id)
        .map { |bill| bills << bill unless existing_ids.include?(bill.id) }

      if bill_infos.present?
        bill_infos.map do |bill_info|
          bill_info.data.map do |bi|
            if (
                 begin
                   bi['amountInCents'].to_i
                 rescue TypeError
                   0
                 end
               ) <= 0
              next
            end
            id = "bill-info-#{bi['name']}"
            bp =
              OpenStruct.new(
                ::BillPayment.new.attributes.symbolize_keys.merge(
                  id: "#{id}-pmt",
                  amount_in_cents: bi['amountInCents'],
                  account: nil,
                  bill: nil,
                  bill_counterparty: nil,
                  creator: nil,
                  canceler: nil,
                  editable?: false,
                  trans: [],
                  transfer: nil
                )
              )
            bills <<
              OpenStruct.new(
                ::Bill.new.attributes.symbolize_keys.merge(
                  account: nil,
                  amount_in_cents: bi['amountInCents'],
                  bill_counterparty: nil,
                  bill_payments: [bp],
                  creator: current_user,
                  deleter: nil,
                  frequency: 'monthly',
                  id: id,
                  name: bi['name'],
                  next_outstanding_bill_payment: bp,
                  source: nil,
                  counterparty: nil,
                  upcoming_or_uncashed_bill_payments: [bp],
                  schedule: nil,
                  transfer: nil,
                  bill_payments_for_reserve_list: ::BillPayment.none
                )
              )
          end
        end
      end
      bills
    end

    private

    def app_version_supports_skipped_bills?
      @app_version_supports_skipped_bills ||=
        Users::AppVersionGate.new(
          required_version: app_version_with_skip_support,
          user_version: current_app_version
        ).access_permitted?
    end

    def app_version_with_skip_support
      @app_version_with_skip_support ||=
        ENV.fetch('APP_VERSION_WITH_SKIP_SUPPORT', nil)
    end
  end
end
