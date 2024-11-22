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
      :underfunded,
      :frequency,
      :owner
    )

    attr_reader :account, :due_date, :include_paychecks

    def resolve(
      account_id:,
      due_date:,
      page: nil, # rubocop:disable Lint/UnusedMethodArgument - Deprecated.
      per_page: nil, # rubocop:disable Lint/UnusedMethodArgument - Deprecated.
      include_paychecks: false
    )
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
        ungenerated_bill_payment_items +
        paycheck_stream_items +
        automation_items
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
            bp.bill.id,
            'Bill',
            bp.bill.name,
            bp.reserved_in_cents,
            bp.bill.reserve_mode,
            bp.status,
            bp.underfunded?,
            bp.bill.frequency,
            bp.bill.creator.name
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
            false,
            bill.frequency,
            bill.creator.name
          )
        )
      end
    end

    def paycheck_stream_items
      return [] unless include_paychecks

      account
        .paycheck_streams
        .not_promoted
        .not_archived
        .with_automatable_frequency
        .where('cached_schedule ? :due_date', due_date:)
        .map do |ps|
          BillAndPayment.new(
            nil,
            nil,
            Item.new(
              ps.latest_amount_in_cents, # :amount_in_cents,
              false, # :autopay,
              'paycheck', # :category,
              due_date, # :due_date,
              '💰', # :emoji,
              ps.id, # :id,
              ps.class.name, # :item_type,
              ps.suggested_automation_name, # :name,
              nil, # :reserved_in_cents,
              nil, # :reserve_mode,
              ps.status_for(due_date), # :status,
              false, # :underfunded,
              ps.frequency, # :frequency,
              ps.owner&.name # :owner
            )
          )
        end
    end

    def automation_items
      return [] unless include_paychecks

      account
        .automations
        .not_deleted
        .active
        .where('cached_schedule ? :due_date', due_date:)
        .map do |a|
        instance = a.instance_for(due_date)
        BillAndPayment.new(
          nil,
          nil,
          Item.new(
            a.amount_in_cents, # :amount_in_cents,
            false, # :autopay,
            nil, # :category,
            due_date, # :due_date,
            '💰', # :emoji,
            instance&.id || a.id, # :id,
            instance.present? ? ::AutomationInstance.name : ::Automation.name, # :item_type,
            a.name, # :name,
            nil, # :reserved_in_cents,
            nil, # :reserve_mode,
            instance&.status || 'not_yet_created', # :status,
            false, # :underfunded
            a.frequency, # :frequency
            a.creator.name # :owner
          )
        )
      end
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
