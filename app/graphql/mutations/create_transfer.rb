module Mutations
  class CreateTransfer < BaseMutation
    description 'Creates a single-time transfer'

    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount of the transfer in cents'
    argument :from_type,
             Types::Enum::TransferrableTypesType,
             required: true,
             description:
               'The type of object that will be the source of the transfer'
    argument :from_id,
             ID,
             required: true,
             description:
               'The id of the object that will be the source of the transfer'
    argument :to_type,
             Types::Enum::TransferrableTypesType,
             required: true,
             description:
               'The type of object that will be the target of the transfer'
    argument :to_id,
             String,
             required: true,
             description:
               'The id of the object that will be the source of the transfer'
    argument :process_at,
             String,
             required: false,
             description:
               'DEPRECATED: The date & time in ISO 8601 format that the transfer should be processed'
    argument :process_on,
             GraphQL::Types::ISO8601Date,
             required: false,
             description:
               'The date in ISO 8601 format that the transfer should be processed'
    argument :process_now,
             Boolean,
             required: false,
             description:
               'Whether the transfer should process immediately (only book transfers)'
    argument :service,
             Types::Enum::TransferServiceType,
             required: false,
             description: 'The service used to transfer - sameday or standard'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description:
               'A collection of any disbursements for the transfer aside from the `to` object'
    argument :context,
             Types::Enum::TransferContext,
             required: false,
             description:
               'The context of the transfer, e.g. paysomeone or transfer'
    argument :notes,
             String,
             required: false,
             description: 'A note that a user may associate with a transfer'
    argument :memo,
             String,
             required: false,
             description: 'A memo for the transfer, e.g. for check issuing'
    argument :original_transfer_id,
             ID,
             required: false,
             description:
               'The ID of a Transfer that instigated the user to retry the transfer'
    argument :include_full_available_account_balance,
             Boolean,
             required: false,
             description: <<~DESC.squish
               Applies only to transfers from Available to Spend. Whether or#{' '}
               not to include funds in the Bill Reserve in the reckoning when#{' '}
               validating & processing this transfer.'
             DESC
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'
    argument :zeta_payee_id,
             ID,
             required: false,
             description: 'Recipient User ID for Zeta Pay transfers'
    argument :is_bill_reserve_funding_transfer,
             Boolean,
             required: false,
             description: <<~DESC.squish
               True if this transfer is a "catch up" bill reserve transfer that targets one or more reserves
             DESC

    field :transfer, Types::TransferType, null: true
    field :persisted, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      amount_in_cents:,
      from_type:,
      from_id:,
      to_type:,
      to_id:,
      is_bill_reserve_funding_transfer: false,
      process_at: Time.now.utc.iso8601,
      process_on: nil,
      process_now: false,
      service: Transfer::DEFAULT_SERVICE,
      disbursements: [],
      context: 'transfer',
      notes: nil,
      memo: nil,
      original_transfer_id: nil,
      include_full_available_account_balance: false,
      idempotency_key: nil,
      zeta_payee_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            transfer: nil,
            persisted: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      data = {
        amount_in_cents:,
        from_type:,
        from_id:,
        to_type:,
        to_id:,
        process_on: process_on.presence || process_at,
        process_now:,
        disbursements:,
        context:,
        notes:,
        memo:,
        service:,
        original_transfer_id:,
        include_full_available_account_balance:,
        zeta_payee_id:,
        is_bill_reserve_funding_transfer:
      }

      if from_id == to_id && from_type == to_type && disbursements.empty?
        return(
          OpenStruct.new(
            transfer: nil,
            persisted: false,
            errors: [error_response('to_id',
                                    'Transfers to and from the same account are not allowed.')]
          )
        )
      end

      if idempotency_key.present?
        begin
          IdempotencyKey.create(
            key: idempotency_key,
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          return(
            OpenStruct.new(
              transfer: nil,
              persisted: false,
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

      creator = Transfers::Creator.new(data:, user: current_user)
      creator.create
      xfer = creator.transfer

      if xfer.persisted? && creator.errors.empty?
        log_event(
          name: 'transfer-created',
          source: 'Mutations::CreateTransfer',
          data: {
            id: xfer.id
          }
        )

        OpenStruct.new(
          transfer: xfer.reload,
          persisted: true,
          errors: []
        )
      else
        if xfer.persisted? && xfer.status != 'canceled'
          xfer.cancel!
        else
          xfer.status = 'canceled'
        end
        log_event(
          name: 'transfer-created-but-canceled',
          source: 'Mutations::CreateTransfer',
          data: {
            id: xfer.id,
            errors: creator.errors.flatten,
            data:
          }
        )
        errors =
          creator
          .errors
          .flatten
          .reject do |e|
            msg = e.with_indifferent_access['error']
            !msg || msg&.include?('could not be found')
          end

        OpenStruct.new(
          transfer: xfer.persisted? ? xfer.reload : xfer,
          persisted: xfer.persisted?,
          errors: errors.map { |e| error_response(e[:field], e[:error]) }
        )
      end
    rescue Transfers::ProcessingError => e
      created_transfer = xfer || creator&.transfer
      log_event(
        name: 'transfer-processing-error',
        source: 'Mutations::CreateTransfer',
        data: {
          error: e.message
        }
      )

      OpenStruct.new(
        transfer: created_transfer&.persisted? ? created_transfer.reload : nil,
        persisted: created_transfer&.persisted? || false,
        errors: [error_response(
          'transfer',
          'Transfer canceled due to a processing error. ' \
          'Try again or contact your Concierge'
        )]
      )
    end
  end
end
