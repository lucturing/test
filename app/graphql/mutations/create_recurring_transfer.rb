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

      if args[:from_id] == args[:to_id] && args[:from_type] == args[:to_type]
        return(
          OpenStruct.new(
            transfer: nil,
            errors: [error_response('to_id', 'Transfers to and from the same account are not allowed.')]
          )
        )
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

        Analytics::Tracker.track_auto_transfer_created(
          user: rt.account.primary_user,
          recurring_transfer: rt,
          ip_address: request_ip
        )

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
