module Mutations
  module Admin
    class CreateInternalAdjustment < BaseMutation
      description 'Allows for an adjustment to the ledger'
      argument :account_id,
               ID,
               required: true,
               description:
                 'The account id the internal adjustment is linked to'
      argument :amount_in_cents,
               Integer,
               required: true,
               description: 'The amount to use for the internal adjustment'
      argument :direction,
               String,
               required: true,
               description:
                 'Indicates if the adjustment should be a debit or credit'
      argument :reason,
               String,
               required: false,
               description: 'Reason for the adjustment'

      field :internal_adjustment,
            Types::InternalAdjustmentType,
            null: true,
            description: 'The newly created internal adjustment'
      field :errors,
            [Types::ErrorType],
            null: true,
            description:
              'Any errors from attempting to create the internal adjustment'

      def resolve(account_id:, amount_in_cents:, direction:, reason: nil)
        unless current_admin
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = ::Account.find_by(id: account_id)
        unless account
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        unless account.eligible_for_adjustment?
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [
                error_response('account', 'not eligible for an adjustment')
              ]
            )
          )
        end

        unless amount_in_cents > 0
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('amount', 'must be greater than 0')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::CreateInternalAdjustment',
          params: {
            account_id: account_id,
            amount_in_cents: amount_in_cents,
            direction: direction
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

        unless internal_account.bank_client == account.bank_client
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [error_response('incompatible', 'bank clients')]
            )
          )
        end

        case direction
        when 'credit'
          to = account
          from = internal_account
          source = internal_account
        when 'debit'
          to = internal_account
          from = account
          source = account
        end

        begin
          ia =
            ::InternalAdjustment.create(
              creator: current_admin,
              from: from,
              to: to,
              code: 'other',
              reason: reason,
              amount_in_cents: amount_in_cents,
              idempotency_key:
                "internal-adjustment-#{account.id}-#{direction}-#{Time.current.beginning_of_minute.iso8601}"
            )

          unless ia.persisted?
            return(
              OpenStruct.new(
                internal_adjustment: nil,
                errors: [
                  path: %w[attributes ia],
                  message: 'could not be persisted'
                ]
              )
            )
          end
        rescue ActiveRecord::RecordNotUnique
          return(
            OpenStruct.new(
              internal_adjustment: nil,
              errors: [
                path: %w[attributes ia],
                message: 'could not be persisted'
              ]
            )
          )
        end

        if (ia.process)
          message = "#{current_admin.first_name} created an Internal Adjustment"
          ia.update(realized_amount_in_cents: ia.amount_in_cents)
          SystemLog.create(
            context: 'admin_action',
            event: 'admin_create_internal_adjustment',
            message: message,
            source: account,
            data: {
              account_id: account_id,
              amount_in_cents: amount_in_cents,
              direction: direction,
              reason: reason
            }
          )
          OpenStruct.new(internal_adjustment: ia, errors: [])
        else
          OpenStruct.new(
            internal_adjustment: nil,
            errors: [
              error_response('internal_adjustment', 'could not be created')
            ]
          )
        end
      end
    end
  end
end
