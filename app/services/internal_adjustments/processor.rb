module InternalAdjustments
  class Processor
    attr_reader :ia, :errors, :xfer

    def initialize(ia:)
      @ia = ia
      @errors = []
      build
    end

    def build
      @xfer =
        Transfer.new(
          from: ia.from,
          to: ia.to,
          amount_in_cents: ia.amount_in_cents,
          process_on: Date.current,
          creator: ia.creator,
          source_ownership_overrider: ia.creator,
          service: Transfer::DEFAULT_SERVICE,
          idempotency_key: ia.idempotency_key + '-processing',
          source: ia
        )
    end

    def process
      if ia.in_processing? || ia.completed_processing?
        @errors << { ia: 'Has already been processed' }
        return false
      end

      ia.update(processing_initiated_at: Time.current)

      if xfer.save
        processor = Transfers::Processor.new(transfer: xfer)
        processor.process

        return false unless xfer.processed_at.present?
        ia.update(processing_completed_at: Time.current)
      else
        xfer
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        return false
      end
    end
  end
end
