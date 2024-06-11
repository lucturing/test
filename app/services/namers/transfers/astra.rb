module Namers
  module Transfers
    class Astra < Base
      def name
        "Sent #{cents_to_dollars_string(amount_less_fee)} to #{to.nickname}"
      end

      def predictive_name
        "Sending #{cents_to_dollars_string(amount_less_fee)} to #{to.nickname}"
      end

      def amount_less_fee
        @amount_less_fee ||= transfer.amount_in_cents - fee
      end

      def fee
        @fee ||=
          if transfer.to.is_a?(Subaccount) && transfer.astra_deposit?
            InternalAdjustments::ChargeCreator.new(source: transfer)
              .chargable_amount
          else
            0
          end
      end
    end
  end
end
