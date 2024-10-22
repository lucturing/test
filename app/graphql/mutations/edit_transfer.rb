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
    argument :memo,
             String,
             required: false,
             description: 'A memo that a user may associate with a transfer'
    argument :process_on, GraphQL::Types::ISO8601Date, required: false

    field :transfer, Types::TransferType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, amount_in_cents: nil, skip: false, notes: nil, memo: nil,
                process_on: nil)
      unless current_user
        return(
          OpenStruct.new(
            transfer: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfer =
        ::Transfer.find_by(id:, account_id: current_user.accounts.pluck(:id))

      unless xfer
        return(
          OpenStruct.new(
            transfer: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if xfer.context != PaySomeone::Query::CONTEXT &&
         (xfer.from_type == 'Counterparty' || xfer.to_type == 'Counterparty') && !(xfer.creator_id == current_user.id)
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

        unless xfer.internal_book? || xfer.external_book? ||
               xfer.bypass_ach_limit
          checker =
            Limits::Checker.new(
              from: xfer.from,
              to: xfer.to,
              limit_type: xfer.limit_type,
              date: xfer.process_on,
              process_now: process_on || xfer.process_now,
              amount_in_cents:,
              obj_id_being_edited: xfer.id
            )

          if checker.insufficient_funds?
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [
                  error_response(
                    'amount_in_cents',
                    "Your current balance is #{cents_to_dollars_string(xfer.account.available_balance)}, and is not enough for this transfer."
                  )
                ]
              )
            )
          elsif checker.errors.present?
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [
                  error_response(
                    'amount_in_cents',
                    "This transfer will exceed your limit for #{xfer.process_on.strftime('%B %-d')}. Either edit the amount or move it to another day."
                  )
                ]
              )
            )
          end

          # Validate the Recurring Transfer amount change if present
          if xfer.recurring_transfer
            xfer.recurring_transfer.amount_in_cents = amount_in_cents
            checker =
              Accounts::TransferConflictChecker.new(
                obj: xfer.recurring_transfer
              )
            if checker.conflicts.present?
              return(
                OpenStruct.new(
                  transfer: nil,
                  errors: [
                    error_response(
                      'amount_in_cents',
                      checker.conflicts.first.values.first
                    )
                  ]
                )
              )
            end
          end
        end

        # if you get this far, amount validations should have passed.
        xfer.amount_in_cents = amount_in_cents if amount_in_cents
        xfer.process_on = process_on if process_on
        xfer.notes = notes if notes
        xfer.memo = memo if memo
        xfer.save

        xfer.update_completion_estimate if process_on

        if xfer.recurring_transfer
          xfer.recurring_transfer.update(amount_in_cents:)
        end
      end

      OpenStruct.new(transfer: xfer, errors: [])
    end
  end
end
