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
            .where(
              bill_payments: {
                canceled_at: nil,
                status: [
                  ::BillPayment::PENDING_STATUS,
                  ::BillPayment::PROCESSED_STATUS,
                  ::BillPayment::ERROR_STATUS,
                  ::BillPayment::SKIPPED_STATUS
                ],
                transaction_appeared_at: nil,
                due_date:
                  1.month.ago.to_date..accounts.last.bill_reserve_window_end
              }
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
                  next_bill_payment: bp,
                  source: nil,
                  counterparty: nil,
                  upcoming_or_uncashed_bill_payments: [bp],
                  schedule: nil,
                  transfer: nil
                )
              )
          end
        end
      end
      bills
    end
  end
end
