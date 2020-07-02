module Mutations
  class EditTransfer < BaseMutation
    description 'Edit an transfer'

    argument :id, ID, required: true
    argument :amount_in_cents, Int, required: false
    argument :skip, Boolean, required: false

    argument :new_pin, Int, required: true

    field :transfer, Types::TransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, amount_in_cents: nil, skip: false)
      unless current_user
        return(
          OpenStruct.new(
            transfer: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfer = Transfer.find_by(creator_id: current_user.id, id: id)

      unless xfer
        return(
          OpenStruct.new(
            transfer: nil, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if amount_in_cents.present?
        if amount_in_cents == 0
          return(
            OpenStruct.new(
              transfer: nil,
              errors: [error_response('amount_in_cents', 'must not be zero')]
            )
          )
        end

        if xfer.update(amount_in_cents: amount_in_cents)
          if xfer.recurring_transfer
            xfer.recurring_transfer.update(amount_in_cents: amount_in_cents)
          end
        end
      end

      if skip && xfer.status != 'canceled'
        xfer.update(
          status: 'canceled', canceled_at: Time.now.utc, canceled_by_user: true
        )
      end

      OpenStruct.new(transfer: xfer, errors: [])
    end
  end
end
