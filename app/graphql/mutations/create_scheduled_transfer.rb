module Mutations
  class CreateScheduledTransfer < BaseMutation
    description 'Creates savings goals for a couple'

    argument :amount_in_cents,
             Integer,
             required: true, description: 'The amount to be transferred'
    argument :frequency,
             Types::TransferFrequencyType,
             required: true,
             description: 'The frequency to auto-transfer funds on'
    argument :from_id,
             ID,
             required: true,
             description:
               'The ID of the source object money is to be transfered from'
    argument :from_type,
             String,
             required: true,
             description:
               'The name of the source object money is to be transfered from'
    argument :to_id,
             ID,
             required: true,
             description:
               'The ID of the target object money is to be transfered to'
    argument :to_type,
             String,
             required: true,
             description:
               'The name of the target object money is to be transfered to'
    argument :auto_day_one,
             Integer,
             required: true,
             description:
               'The first day number of the transfer relative to the frequency. Weekly should be between 1 and 7, monthly between 1 and 31 (depending on day count)'
    argument :auto_day_two,
             Integer,
             required: false,
             description:
               'The second day number of the transfer relative to the frequency (2x only). Should between 1 and 31 (depending on day count in the month)'
    argument :auto_month_one,
             Integer,
             required: false,
             description:
               'The month number for the first day when needed for transferring. Between 1-12'
    argument :auto_month_two,
             Integer,
             required: false,
             description:
               'The month number for the second day when needed for transferring. Between 1-12'

    field :scheduled_transfer, [Types::ScheduledTransferType], null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            scheduled_transfer: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      creator =
        ScheduledTransfers::Creator.new(data: args.to_h, user: current_user)
      creator.create
      if creator.scheduled_transfer.persisted?
        OpenStruct.new(
          scheduled_transfer: creator.scheduled_transfer, errors: []
        )
      else
        OpenStruct.new(
          scheduled_transfer: nil,
          errors:
            creator.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
        errors << creator.errors
      end
    end
  end
end
