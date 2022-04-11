module InternalAdjustments
  class Processor
    attr_reader :ia, :errors, :xfer, :book_only

    def initialize(ia:, book_only: true)
      @ia = ia
      @book_only = book_only
      @errors = []
    end

    def xfer
      @xfer ||=
        Transfer.new(
          from: ia.from,
          to: ia.to,
          amount_in_cents: ia.amount_in_cents,
          process_on: Date.current,
          creator: ia.creator,
          source_ownership_overrider: ia.creator,
          service: Transfer::ON_DEMAND_SERVICE,
          idempotency_key: ia.idempotency_key + '-processing',
          root_adjustment_id: ia.id,
          source: ia,
          bypass_account_locked: ia.code == InternalAdjustment::CHARGE_OFF_CODE
        )
    end

    def process
      if ia.in_processing? || ia.completed_processing?
        @errors << { ia: 'Has already been processed' }
        return nil
      end

      if ia.canceled?
        @errors << { ia: 'Was previously canceled' }
        return nil
      end

      ikey =
        begin
          IdempotencyKey.create(
            key: "ia-processor-#{ia.id}",
            location: self.class.name
          )
        rescue ActiveRecord::RecordNotUnique
          @errors << { ia: 'Has already been processed' }
          return nil
        end

      if book_only
        provider = Transfers::ProviderDeriver.which_for(xfer)
        if provider != Transfer::BOOK_KEY
          @errors << {
            ia: "This adjustment cannot be processed for #{provider} provider"
          }
          return nil
        end
      end

      begin
        xfer.save
      rescue ActiveRecord::RecordNotUnique
        ErrorLog.create(
          location: "#{self.class}#process",
          message: 'Internal Adjustment failed to process',
          source: ia,
          escalation: 'ops'
        )
      end

      if xfer.persisted?
        ia.update(processing_initiated_at: Time.current)
        processor = Transfers::Processor.new(transfer: xfer)
        processor.process(
          skip_pending_closure_check:
            ia.code == InternalAdjustment::CHARGE_OFF_CODE
        )

        if xfer.processed_at.present?
          ia.update(processing_completed_at: Time.current, status: 'processed')
        else
          ErrorLog.create(
            location: "#{self.class}#process",
            message: 'Internal Adjustment failed to process transfer',
            source: xfer,
            escalation: 'ops',
            data: {
              internal_adjustment_id: ia.id
            }
          )
          return nil
        end
      else
        xfer
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        return nil
      end
    end
  end
end
