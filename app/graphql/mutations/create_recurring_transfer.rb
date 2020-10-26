module Mutations
  class CreateRecurringTransfer < BaseMutation
    description 'Creates recurring (or onetime) transfers for in the future'

    argument :amount_in_cents,
             Integer,
             required: true, description: 'The amount to be transferred'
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
    argument :bill_info_partner_notify,
             Boolean,
             required: false,
             description:
               'Should we notify the partner of the split amounts from bill info?'

    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            recurring_transfer: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      creator =
        RecurringTransfers::Creator.new(
          data: args.except(:bill_info_partner_notify).to_h,
          user: current_user,
          bill_info_notification: args[:bill_info_partner_notify]
        )
      creator.create
      if creator.recurring_transfer.persisted?
        if args[:bill_info_partner_notify]
          ActivityEvent.create(
            event: Activity::Transfers::BillInfoTransferCreated::EVENT,
            user: current_user.partner,
            meta: { id: creator.recurring_transfer.id }
          )
        end
        OpenStruct.new(
          recurring_transfer: creator.recurring_transfer, errors: []
        )
      else
        OpenStruct.new(
          recurring_transfer: nil,
          errors:
            creator.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
      end
    end
  end
end
