module Mutations
  module Admin
    class ProcessTransfer < BaseMutation
      argument :id, ID, required: true
      argument :wire_approval_reason, String, required: false

      field :transfer, Types::TransferType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, wire_approval_reason: nil)
        unless current_admin.present?
          return(
            OpenStruct.new(
              transfer: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        xfer = Transfer.find_by(id: id)

        unless xfer.present?
          return(
            OpenStruct.new(
              transfer: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if ENV.fetch('SERVER_ENV', 'production') == 'production' && !xfer.wire?
          return(
            OpenStruct.new(
              transfer: nil,
              errors: [
                error_response('id', 'THIS IS NOT AVAILABLE IN PRODUCTION')
              ]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        unless xfer.status == 'hold'
          return(
            OpenStruct.new(
              transfer: nil,
              errors: [error_response('id', 'Is not in a processable state.')]
            )
          )
        end

        if xfer.wire?
          unless wire_approval_reason.present?
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [error_response('reason', 'is not present')]
              )
            )
          end
          xfer.update(
            wire_approval_reason: wire_approval_reason,
            approved_by_id: current_admin.id
          )
          unless xfer.account.last_current_balance >=
                   (xfer.amount_in_cents + Fee::FEES[Fee::WIRE_KEY])
            return(
              OpenStruct.new(
                transfer: nil,
                errors: [
                  error_response(
                    'account_id',
                    'This account does not have enough funds to cover the Fee and the Wire.'
                  )
                ]
              )
            )
          end
        end

        xfer.update(process_on: Date.today)
        processor = Transfers::Processor.new(transfer: xfer)
        processor.process

        return(
          OpenStruct.new(
            transfer: xfer.reload,
            errors:
              processor.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end
    end
  end
end
