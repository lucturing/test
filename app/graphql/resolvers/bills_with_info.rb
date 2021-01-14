module Resolvers
  class BillsWithInfo < BaseResolver
    argument :filter,
             String,
             required: false,
             description: 'Any filters were applying - defaults to `upcoming`'
    type [Types::BillType], null: true

    def resolve(filter: 'upcoming')
      return ::Bill.none unless current_user

      bills = ::Bill.where(account_id: current_user.accounts.map(&:id))

      if filter == 'upcoming'
        bills =
          bills.joins(:bill_payments).where(
            bill_payments: {
              canceled_at: nil,
              tp_status: [nil, 'pending', 'processing', 'sent'],
              due_date:
                Date.today..current_user.main_account.bill_reserve_window_end
            }
          )
      end

      bill_info = current_user.relationships.active.last&.bill_info

      bills = bills.to_a
      if bill_info
        bill_info.data.map do |bi|
          bills <<
            OpenStruct.new(
              id: "bill-info-#{bi['name']}",
              name: bi['name'],
              amount_in_cents: bi['amountInCents'],
              bill_payments: [],
              day_one: nil,
              day_two: nil,
              frequency: 'monthly',
              month_one: nil,
              month_two: nil,
              starts_on: nil,
              account: nil,
              bill_counterparty: nil,
              creator: current_user,
              deleter: nil,
              deleted_at: nil,
              split_data: {}
            )
        end
      end
      bills
    end
  end
end
