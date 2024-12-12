module Mutations
  class CreateDeferredTransfer < BaseMutation
    include TransferrableLookup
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
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'
    argument :trigger_object_id,
             ID,
             required: true,
             description: 'The id of the object that triggers this to process'
    argument :trigger_object_type,
             String,
             required: true,
             description: 'The type of the object that triggers this to process'
    argument :trigger,
             String,
             required: true,
             description:
               'The codename of the trigger used to trigger this transfer'

    field :deferred_transfer, Types::DeferredTransferType, null: true
    field :errors, [Types::ErrorType], null: true

    alias user current_user

    def resolve(
      amount_in_cents:,
      from_type:,
      from_id:,
      trigger_object_id:,
      trigger_object_type:,
      trigger:,
      idempotency_key: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            deferred_transfer: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      errors = []
      if idempotency_key.present?
        begin
          IdempotencyKey.create(
            key: idempotency_key,
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          errors << {
            idempotency_key:
              'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
          }
        end
      end

      if trigger_object_type != 'User'
        errors << { trigger_object_type: 'Must be a User' }
      end

      unless trigger.in?(DeferredTransfer::SUPPORTED_TRIGGERS)
        errors << { trigger: 'Is not a currently supported trigger' }
      end

      from = obj_for_type(type: from_type, id: from_id)
      unless from.present?
        errors << {
          from_id:
            'Must be an Account, Subaccount, Goal, BillReserve or Counterparty this user has access to.'
        }
      end

      if from.is_a?(Counterparty) && from.high_risk? && (amount_in_cents > Transfer::HIGH_RISK_ACH_LIMIT_IN_CENTS)
        errors << {
          amount_in_cents:
            'This transfer will exceed your limit. Please contact your Concierge for more information.'
        }
      end

      checker =
        Limits::Checker.new(
          from:,
          to: nil,
          limit_type: 'ach_debit',
          amount_in_cents:,
          user: current_user,
          date: Date.today,
          process_now: true
        )

      if checker.errors.any?
        errors << { amount_in_cents: checker.errors.first.values.first }
      end

      trigger_object =
        if trigger_object_type == 'User'
          if trigger_object_id.to_i.in?(
            [current_user.id] + current_user.partner_ids
          )
            User.find_by(id: trigger_object_id)
          else
            errors << {
              trigger_object_id:
                'Must be a User associated with the current user.'
            }
          end
        else
          errors << {
            trigger_object_id:
              'Must be a User associated with the current user.'
          }
        end

      if errors.present?
        return(
          OpenStruct.new(
            deferred_transfer: nil,
            errors:
              errors.map { |e| error_response(e.keys.first, e.values.first) }
          )
        )
      end

      xfer =
        DeferredTransfer.create(
          from:,
          amount_in_cents:,
          trigger_object:,
          creator: current_user,
          trigger:
        )

      if xfer.persisted?
        log_event(
          name: 'deferred-transfer-created',
          source: self.class.name,
          data: {
            id: xfer.id
          }
        )
        # expire other processable deferred transfers for the same trigger
        DeferredTransfer
          .processable
          .where.not(id: xfer.id)
          .where(
            trigger_object:,
            trigger:
          ).each do |dt|
          DeferredTransfers::Expirer.new(deferred_transfer: dt).process
        end

        OpenStruct.new(deferred_transfer: xfer.reload, errors: [])
      else
        OpenStruct.new(
          deferred_transfer: xfer.persisted? ? xfer.reload : xfer,
          errors: model_errors(xfer)
        )
      end
    end
  end
end
