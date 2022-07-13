module InternalAdjustments
  module AmountAdjusters
    class OutOfNetworkAtmFee < Base
      def process
        # general processing has no interruptions
        unless source.is_a?(CardEvent)
          @errors << { interruption: 'Source object is not a CardEvent' }
        end

        # if theres some money, but not enough for the full charge
        if ia.from.last_available_balance > 0 &&
             ia.from.last_available_balance < ia.amount_in_cents
          ia.update(amount_in_cents: ia.from.last_available_balance)
        end
      end
    end
  end
end
