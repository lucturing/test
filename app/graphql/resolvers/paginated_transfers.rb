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

      # Substitute transfers that have a AutomationInstance as a source with a AutomationInstanceTransfer
      xfers =
        base
          .map do |xfer|
            if xfer.source_type == 'AutomationInstance' ||
                 xfer.spawned_automation_instances.present?
              automation_instance =
                if xfer.source_type == 'AutomationInstance'
                  xfer.source
                else
                  xfer.spawned_automation_instances.first
                end
              presentation = AutomationInstanceTransfer.new(automation_instance)

              # Guards against an edge case where a child transfer is
              # unprocessed, but the parent AutomationInstance is processed
              if mapped_filter != 'history' &&
                   presentation.status.in?(
                     ::AutomationInstance::PROCESSED_STATUSES
                   )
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

      automations =
        ::AutomationInstance
          .pending
          .where('process_on >= ?', Date.current)
          .joins(:automation)
          .where(automations: { account_id: account.id })
          .merge(::Automation.active.not_deleted)
          .distinct || []

      unprocessed_automations =
        if filter == 'scheduled'
          automations.upcoming
        elsif filter == 'historical'
          ::AutomationInstance
            .canceled
            .or(::AutomationInstance.expired)
            .or(::AutomationInstance.errored)
            .joins(:automation)
            .where(automations: { account_id: account.id })
            .merge(::Automation.active.not_deleted)
            .distinct
        else
          ::AutomationInstance.none
        end.map { |ai| AutomationInstanceTransfer.new(ai) }

      xfers + unprocessed_automations
    end
  end
end
