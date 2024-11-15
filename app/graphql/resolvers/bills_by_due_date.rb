module Resolvers
  class BillsByDueDate < BaseResolver
    type [Types::CalendarEntryType], null: true

    argument :account_id, ID, required: true
    argument :due_date, GraphQL::Types::ISO8601Date, required: true
    argument :include_paychecks, Boolean, required: false, default_value: false

    self::BillAndPayment = Struct.new(:bill, :bill_payment, :item)
    self::Item = Struct.new(
      :amount_in_cents,
      :autopay,
      :category,
      :due_date,
      :emoji,
      :id,
      :item_type,
      :name,
      :reserved_in_cents,
      :reserve_mode,
      :status,
      :underfunded
    )

    attr_reader :account, :due_date, :include_paychecks

    def resolve(account_id:,
                due_date:,
                page: 1,
                per_page: 3,
                include_paychecks: false)
      return nil unless current_user

      @due_date = due_date
      @include_paychecks = include_paychecks
      @account =
        current_user
        .accounts
        .includes(:bill_payments, bills: :bill_payments)
        .find_by(id: account_id)
      items
    end

    private

    def items
      generated_bill_payment_items +
        ungenerated_bill_payment_items
    end

    def generated_bill_payment_items
      bill_payments.map do |bp|
        BillAndPayment.new(
          bp.bill,
          bp,
          Item.new(
            bp.amount_in_cents,
            bp.bill.autopay,
            bp.bill.category,
            bp.due_date,
            bp.bill.emoji,
            bp.id,
            'BillPayment',
            bp.bill.name,
            bp.reserved_in_cents,
            bp.bill.reserve_mode,
            bp.status,
            bp.underfunded?
          )
        )
      end
    end

    def ungenerated_bill_payment_items
      scheduled_bills.map do |bill|
        BillAndPayment.new(
          bill,
          OpenStruct.new(
            id: nil,
            due_date:,
            amount_in_cents: bill.amount_in_cents,
            reserved_in_cents:
              if bill.smart_reserve?
                0
              else
                bill.bill_reserve&.balance_in_cents || 0
              end,
            underfunded?: false,
            status: 'not_yet_created'
          ),
          Item.new(
            bill.amount_in_cents,
            bill.autopay,
            bill.category,
            due_date,
            bill.emoji,
            bill.id,
            'Bill',
            bill.name,
            if bill.smart_reserve?
              0
            else
              bill.bill_reserve&.balance_in_cents || 0
            end,
            bill.reserve_mode,
            'not_yet_created',
            false
          )
        )
      end
    end

    def paycheck_stream_items
      return [] unless include_paychecks

      account.paycheck_streams
    end

    def bill_payments
      @bill_payments ||=
        ::BillPayment
        .joins(:bill)
        .not_canceled
        .where(
          account:,
          due_date:,
          bill: {
            deleted_at: nil
          }
        )
    end

    def scheduled_bills
      @scheduled_bills ||=
        ::Bill
        .not_deleted
        .where(account:)
        .where.not(id: bill_payments.select(:bill_id))
        .where('cached_schedule ? :due_date', due_date:)
    end
  end
end
