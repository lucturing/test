module Resolvers
  class PaginatedTransfers < BaseResolver
    type [Types::TransferType], null: true

    argument :obj_id, ID, required: true
    argument :obj_type, String, required: true
    argument :filter, Types::Enum::TransferFilterType, required: true
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    def resolve(obj_id:, obj_type:, filter:, page: 1, per_page: 50)
      return ::Transfer.none unless current_user && obj_type == 'Account'

      account = current_user.accounts.find_by(id: obj_id)

      mapped_filter =
        if filter == 'scheduled'
          'current_and_future'
        elsif filter == 'in_progress'
          'pending'
        elsif filter == 'historical'
          'history'
        end

      base =
        ::Transfers::Filtered
          .new(user: current_user, account: account, filter: mapped_filter)
          .transfers
          .where(context: 'transfer')
          .order(process_on: :desc)
          .paginate(page: page, per_page: per_page)

      # Substitute transfers that have a PaydayInstance as a source with a PaydayAutomationTransfer
      xfers =
        base
          .map do |xfer|
            if xfer.source_type == 'PaydayInstance'
              presentation = PaydayAutomationTransfer.new(xfer.source)

              # Guards against an edge case where a child transfer is
              # unprocessed, but the parent PaydayInstance is processed
              if mapped_filter != 'history' &&
                   presentation.status.in?(::PaydayInstance::PROCESSED_STATUSES)
                nil
              else
                presentation
              end
            else
              xfer
            end
          end
          .compact
          .uniq { |xfer| xfer.id }

      paydays =
        ::PaydayInstance
          .pending
          .where('process_on >= ?', Date.current)
          .joins(:paycheck)
          .where(paychecks: { account_id: account.id })
          .merge(::Paycheck.active.not_deleted)
          .distinct || []

      unprocessed_paydays =
        if filter == 'scheduled'
          paydays.upcoming
        elsif filter == 'historical'
          ::PaydayInstance
            .canceled
            .or(::PaydayInstance.expired)
            .joins(:paycheck)
            .where(paychecks: { account_id: account.id })
            .merge(::Paycheck.active.not_deleted)
            .distinct
        else
          ::PaydayInstance.none
        end.map { |payday| PaydayAutomationTransfer.new(payday) }

      xfers + unprocessed_paydays
    end
  end
end
