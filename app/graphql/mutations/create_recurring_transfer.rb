module Mutations
  class CreateRecurringTransfer < BaseMutation
    description 'Creates recurring (or onetime) transfers for in the future'

    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount to be transferred'
    argument :frequency,
             Types::Enum::TransferFrequencyType,
             required: true,
             description: 'The frequency to auto-transfer funds on'
    argument :from_id,
             ID,
             required: true,
             description:
               'The ID of the source object money is to be transfered from'
    argument :from_type,
             Types::Enum::TransferrableTypesType,
             required: true,
             description:
               'The name of the source object money is to be transfered from'
    argument :to_id,
             ID,
             required: true,
             description:
               'The ID of the target object money is to be transfered to'
    argument :to_type,
             Types::Enum::TransferrableTypesType,
             required: true,
             description:
               'The name of the target object money is to be transfered to'
    argument :day_one,
             Integer,
             required: false,
             description:
               'The first day number of the transfer relative to the frequency. Weekly should be between 1 and 7, monthly between 1 and 31 (depending on day count)'
    argument :day_two,
             Integer,
             required: false,
             description:
               'The second day number of the transfer relative to the frequency (2x only). Should between 1 and 31 (depending on day count in the month)'
    argument :month_one,
             Integer,
             required: false,
             description:
               'The month number for the first day when needed for transferring. Between 1-12'
    argument :month_two,
             Integer,
             required: false,
             description:
               'The month number for the second day when needed for transferring. Between 1-12'
    argument :starts_at,
             String,
             required: false,
             description: 'The date that the schedule should start based on'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description:
               'A collection of any disbursements for the transfer aside from the `to` object'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :first_transfer, Types::TransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            recurring_transfer: nil,
            first_transfer: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if args[:idempotency_key].present?
        begin
          IdempotencyKey.create(
            key: args[:idempotency_key],
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          return(
            OpenStruct.new(
              recurring_transfer: nil,
              first_transfer: nil,
              errors: [
                error_response(
                  'idempotency_key',
                  'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                )
              ]
            )
          )
        end
      end

      creator =
        RecurringTransfers::Creator.new(
          data: args.to_h.without(:idempotency_key),
          user: current_user
        )
      creator.create
      if creator.recurring_transfer.persisted?
        log_event(
          name: 'recurring-transfer-created',
          source: 'Mutations::CreateRecurringTransfer',
          data: {
            id: creator.recurring_transfer.id
          }
        )
        rt = creator.recurring_transfer
        is_first = RecurringTransfer.where(account_id: rt.account_id).count < 2
        if is_first
          initial_user = rt.account.users.order(:created_at).first
          Analytics::Branch.track_custom(
            global_id: initial_user.global_id,
            event: 'Auto_Transfer_Created',
            ip:
              initial_user
                .analytics_events
                .where.not(ip_address: nil)
                .last
                &.ip_address
          )
          Analytics::Facebook.new.log_event(
            event_name: 'Auto_Transfer_Created',
            user: initial_user
          )
          Analytics::Ga.new.log_event(
            event_name: 'Auto_Transfer_Created',
            user: initial_user
          )
          AsyncClientEvent.create(
            user: initial_user,
            name: 'Auto_Transfer_Created',
            target: 'firebase'
          )
        end
        OpenStruct.new(
          recurring_transfer: rt,
          first_transfer: rt.transfers.order(:process_on).first,
          errors: []
        )
      else
        log_event(
          name: 'recurring-transfer-creation-failed',
          source: 'Mutations::CreateRecurringTransfer',
          data: {
            errors: creator.errors.flatten
          }
        )
        OpenStruct.new(
          recurring_transfer: nil,
          first_transfer: nil,
          errors:
            creator
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
