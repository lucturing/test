module InternalAdjustments
  class Refunder
    attr_reader :ia, :reason, :refund_ia, :admin, :internal_account, :errors

    def initialize(ia:, reason: nil, admin: nil)
      @ia = ia
      @reason = reason
      @refund_ia = nil
      @admin = admin || Admin.system_account
      @internal_account = ::InternalAccount.fees_account
      @errors = []
    end

    def process
      # check the ia exists, has been processed already, and has not been refunded
      if ia.blank?
        errors << {
          internal_adjustment: 'InternalAdjustment could not be found'
        }
        return false
      end

      if ia.reload.processing_completed_at.blank?
        errors << {
          internal_adjustment: 'InternalAdjustment has not completed processing'
        }
        return false
      end

      if ::InternalAdjustment.exists?(
           idempotency_key: ia.reversal_idempotency_key
         )
        errors << {
          internal_adjustment: 'InternalAdjustment has already been refunded'
        }
        return false
      end

      # create a new InternalAdjustment to refund the original
      @refund_ia =
        ::InternalAdjustment.create(
          creator: admin,
          from: ia.to,
          to: ia.from,
          reason: reason,
          code: ia.reversal_code,
          amount_in_cents: ia.amount_in_cents,
          idempotency_key: ia.reversal_idempotency_key
        )

      unless refund_ia.persisted?
        ErrorLog.create(
          location: "#{self.class.name}#process",
          source: ia,
          message: 'InternalAdjustment could not be refunded',
          data: {
            internal_adjustment_id: ia.id,
            errors: refund_ia.errors.full_messages
          }
        )
        errors << {
          internal_adjustment: 'InternalAdjustment could not be refunded'
        }
        return false
      end

      if refund_ia.process
        true
      else
        ErrorLog.create(
          location: "#{self.class.name}#process",
          source: ia,
          message: 'Refund InternalAdjustment could not be processed',
          data: {
            internal_adjustment_id: ia.id,
            errors: ia.processor.errors
          }
        )
        errors << {
          internal_adjustment: 'InternalAdjustment could not be processed'
        }
        false
      end
    end
  end
end
