module Mutations
  module Admin
    class RefundInternalAdjustment < BaseMutation
      description 'Allows refunding of an internal adjustment'
      argument :internal_adjustment_id,
               ID,
               required: true,
               description:
                 'The id of the internal adjustment that needs to be refunded'
      argument :reason,
               String,
               required: true,
               description: 'Reason for refunding the internal adjustment'

      field :internal_adjustment,
            Types::InternalAdjustmentType,
            null: true,
            description: 'The newly created internal adjustment'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attempting to create the internal adjustment'

      def resolve(internal_adjustment_id:, reason:)
        unless current_admin
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        ia = ::InternalAdjustment.find_by(id: internal_adjustment_id)

        unless ia
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('ia', 'could not be found')]
            )
          )
        end

        unless ia.processing_completed_at.present?
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [
                error_response(
                  'current_adjustment',
                  'has not completed processing'
                )
              ]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::RefundInternalAdjustment',
          params: {
            internal_adjustment_id: internal_adjustment_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        internal_account = ::InternalAccount.fees_account

        unless internal_account
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('internal_account', 'could not be found')]
            )
          )
        end

        code = ia.code === 'wire_fee' ? 'wire_return' : 'atm_return'

        refund_ia =
          ::InternalAdjustment.create(
            creator: current_admin,
            from: ia.to,
            to: ia.from,
            reason: reason,
            code: code,
            amount_in_cents: ia.amount_in_cents,
            idempotency_key:
              "refund-internal-adjustment-#{ia.from.id}-#{ia.to.id}-#{Time.current.beginning_of_hour.iso8601}"
          )

        unless refund_ia.persisted?
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [
                path: %w[attributes refund],
                message: 'could not be persisted'
              ]
            )
          )
        end

        if (refund_ia.process)
          OpenStruct.new(internal_adjustment: ia, errors: [])
        else
          OpenStruct.new(
            internal_adjustment: nil,
            errors: [error_response('refund', 'could not be created')]
          )
        end
      end
    end
  end
end
