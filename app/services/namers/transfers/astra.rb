module Namers
  module Transfers
    class Astra < Base
      def name
        "Sent #{
          cents_to_dollars_string(transfer.amount_in_cents)
        } to #{to.nickname}"
      end

      def predictive_name
        "Sending #{cents_to_dollars_string(transfer.amount_in_cents)} to #{to.nickname}"
      end
    end
  end
end
