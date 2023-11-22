module InternalAdjustments
  class Processor
    attr_reader :ia,
                :errors,
                :xfer,
                :book_only,
                :processing_interruptor,
                :amount_adjuster

    def initialize(ia:, book_only: true)
      @ia = ia
      @book_only = book_only
      check_for_initial_errors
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
          bypass_account_locked: ia.code == InternalAdjustment::CHARGE_OFF_CODE,
          include_full_available_account_balance: true
        )
    end

    def process
      # do not continue if there are errors present
      if @errors.present?
        if @errors.map(&:keys).flatten.include?(:interruption)
          ia.cancel(reason: @errors.map(&:values).flatten.join(', '))
        end
        return nil
      end

      run_adjustments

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
          if xfer.status.in?(%w[canceled error])
            ia.cancel(reason: xfer.error_message)
            @errors << { transfer: xfer.error_message }
            return nil
          else
            ia.update(
              processing_completed_at: Time.current,
              status: 'processed'
            )
          end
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

    private

    def check_for_initial_errors
      @processing_interruptor =
        if ia.code.in?(
             [Fee::OUT_OF_NETWORK_ATM_KEY, Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY]
           )
          ProcessingInterruptors::OutOfNetworkAtmFee
        elsif ia.code == Fee::FOREIGN_TRANSACTION_KEY
          ProcessingInterruptors::ForeignTransactionFee
        else
          ProcessingInterruptors::General
        end.new(ia: ia)

      # process for things to interrupt, and if errors are present, stop
      processing_interruptor.process
      @errors = processing_interruptor.errors
    end

    def run_adjustments
      @amount_adjuster =
        if ia.code.in?(
             [Fee::OUT_OF_NETWORK_ATM_KEY, Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY]
           )
          AmountAdjusters::OutOfNetworkAtmFee
        elsif ia.code == Fee::FOREIGN_TRANSACTION_KEY
          AmountAdjusters::ForeignTransactionFee
        else
          AmountAdjusters::General
        end.new(ia: ia)
      amount_adjuster.process
    end
  end
end
