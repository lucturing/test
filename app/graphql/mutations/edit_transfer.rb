module Mutations
  class EditTransfer < BaseMutation
    include ApplicationHelper

    description 'Edit an transfer'

    argument :id, ID, required: true
    argument :amount_in_cents, Int, required: false
    argument :notes,
             String,
             required: false,
             description: 'A note that a user may associate with a transfer'

    field :transfer, Types::TransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, amount_in_cents: nil, skip: false, notes: nil)
      unless current_user
        return(
          OpenStruct.new(
            transfer: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfer = ::Transfer.find_by(creator_id: current_user.id, id: id)

      unless xfer
        return(
          OpenStruct.new(
            transfer: nil,
            errors: [error_response('id', 'could not be found')]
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

        unless xfer.internal_book?
          checker =
            Limits::Checker.new(
              from: xfer.from,
              to: xfer.to,
              limit_type: xfer.limit_type,
              date: xfer.process_on,
              amount_in_cents: amount_in_cents
            )
          if checker.errors.present?
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [
                  error_response(
                    'amount_in_cents',
                    'This transfer will exceed your limit. Change the send date or lower the amount.'
                  )
                ]
              )
            )
          end

          # Validate the Transfer amount change
          xfer.amount_in_cents = amount_in_cents
          checker = Accounts::TransferConflictChecker.new(obj: xfer)

          unless checker.valid?
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [
                  error_response(
                    'amount_in_cents',
                    checker.error_message_for_response
                  )
                ]
              )
            )
          end

          # Validate the Recurring Transfer amount change if present
          if xfer.recurring_transfer
            xfer.recurring_transfer.amount_in_cents = amount_in_cents
            unless recurring_transfer_checker(xfer.recurring_transfer).valid?
              return(
                OpenStruct.new(
                  transfer: nil,
                  errors: [
                    error_response(
                      'amount_in_cents',
                      recurring_transfer_checker(xfer.recurring_transfer)
                        .error_message_for_response
                    )
                  ]
                )
              )
            end
          end
        end

        # if you get this far, amount validations should have passed.
        if xfer.update(amount_in_cents: amount_in_cents, notes: notes)
          if xfer.recurring_transfer
            xfer.recurring_transfer.update(amount_in_cents: amount_in_cents)
          end
        end
      end

      OpenStruct.new(transfer: xfer, errors: [])
    end

    def recurring_transfer_checker(obj)
      @checker ||= Accounts::TransferConflictChecker.new(obj: obj)
    end
  end
end
