module InternalAdjustments
  module ProcessingInterruptors
    class OutOfNetworkAtmFee < Base
      def process
        # general processing has no interruptions
        unless source.is_a?(CardEvent)
          @errors << { interruption: 'Source object is not a CardEvent' }
        end

        unless has_prerequisites?
          msg =
            'CardEvent does not have associated transaction data to fact check charge-ability.'
          ErrorLog.create(
            location: "#{self.class}#process",
            message: msg,
            source: ia,
            data: {
              ia_id: ia.id
            }
          )
          @errors << { interruption: msg }
        end

        return @errors.empty?
      end

      # The card event should have an associated transaction, and it should have a debited amount
      def has_prerequisites?
        return false unless source.tran.present?
        source.tran.amount_in_cents < 0
      end
    end
  end
end
