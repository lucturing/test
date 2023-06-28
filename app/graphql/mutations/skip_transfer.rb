module Mutations
  class SkipTransfer < BaseMutation
    description 'Skip a specific transfer for a recurring transfer'

    argument :recurring_transfer_id,
             ID,
             required: false,
             description:
               'The ID of the RecurringTransfer that the transfer is for'
    argument :transfer_id,
             ID,
             required: true,
             description:
               'The ID of the Transfer for the RecurringTransfer that is to be skipped'

    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :transfer, Types::TransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(recurring_transfer_id: nil, transfer_id:)
      unless current_user
        return(
          OpenStruct.new(
            recurring_transfer: nil,
            transfer: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfer =
        ::Transfer.find_by(
          id: transfer_id,
          account_id: current_user.accounts.pluck(:id)
        )

      unless xfer
        log_event(
          name: 'transfer-skip-failed',
          source: 'Mutations::SkipTransfer',
          data: {
            id: transfer_id,
            recurring_transfer_id: recurring_transfer_id,
            errors: [error_response('transfer_id', 'could not be found')]
          }
        )
        return(
          OpenStruct.new(
            recurring_transfer: nil,
            transfer: nil,
            errors: [error_response('transfer_id', 'could not be found')]
          )
        )
      end

      xfer.cancel!(by_user: true) if xfer.status != 'canceled'

      recurring =
        if recurring_transfer_id
          current_user.recurring_transfers.find_by(id: recurring_transfer_id)
        elsif xfer.recurring_transfer
          xfer.recurring_transfer
        else
          nil
        end

      recurring.create_next_transfer_from_skip if recurring

      log_event(
        name: 'transfer-skipped',
        source: 'Mutations::SkipTransfer',
        data: {
          id: transfer_id,
          recurring_transfer_id: recurring_transfer_id
        }
      )

      OpenStruct.new(transfer: xfer, recurring_transfer: recurring, errors: [])
    end
  end
end
