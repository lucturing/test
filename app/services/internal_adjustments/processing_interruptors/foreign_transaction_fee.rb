module InternalAdjustments
  module ProcessingInterruptors
    class ForeignTransactionFee < Base
      def process
        # general processing has no interruptions
        unless source.is_a?(CardEvent)
          @errors << { interruption: 'Source object is not a CardEvent' }
        end

        unless source.tran.present?
          @errors << {
            interruption:
              'CardEvent does not have associated transaction data to fact check charge-ability.'
          }
          return false
        end

        unless source.tran.amount_in_cents < 0
          msg = 'The Trans from the card event is not a debit.'
          ErrorLog.create(
            location: "#{self.class}#process",
            message: msg,
            source: ia,
            data: {
              ia_id: ia.id
            }
          )
          @errors << { interruption: msg }
          return false
        end

        if ia.from.forex_exempt?
          @errors << {
            interruption: 'Account is exempt from foreign transaction fees.'
          }
          return false
        end

        if ia.from.last_available_balance == 0
          msg =
            'Account for card event has a $0 balance and cannot be charged fees.'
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
    end
  end
end
