module InternalAdjustments
  module AmountAdjusters
    class ForeignTransactionFee < Base
      def process
        # general processing has no interruptions
        unless source.is_a?(CardEvent)
          @errors << { interruption: 'Source object is not a CardEvent' }
        end

        # check the actual transaction amount and adjust the fee accordingly
        set_derived_amount_in_cents if ia.source.tran.amount_in_cents.present?

        # if theres some money, but not enough for the full charge
        if ia.from.last_available_balance > 0 &&
             ia.from.last_available_balance < ia.amount_in_cents
          ia.update(amount_in_cents: ia.from.last_available_balance)
        end
      end

      def set_derived_amount_in_cents
        @derived_amount_in_cents ||=
          (
              ia.source.tran.amount_in_cents *
                Fee::FEES[:foreign_transaction_fee_percent]
            )
            .abs
            .ceil
            .tap do |fee|
              if fee != ia.amount_in_cents
                ErrorLog.create(
                  location: "#{self.class}#process",
                  source: ia,
                  message: 'Foreign transaction fee amount mismatch.',
                  data: {
                    ia_fee: ia.amount_in_cents,
                    transaction_amount_fee: fee
                  }
                )
              end
              ia.update(amount_in_cents: fee)
            end
      end
    end
  end
end
