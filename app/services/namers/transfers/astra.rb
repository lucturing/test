module Namers
  module Transfers
    class Astra < Base
      def name
        "#{verb} #{
          cents_to_dollars_string(transfer.amount_in_cents)
        } to #{to.nickname}"
      end

      def predictive_name
        "#{predictive_verb} #{cents_to_dollars_string(transfer.amount_in_cents)} to #{to.nickname}"
      end

      private

      def verb
        transfer_direction == DIRECTIONS[:incoming] ? 'Added' : 'Sent'
      end

      def predictive_verb
        transfer_direction == DIRECTIONS[:incoming] ? 'Adding' : 'Sending'
      end
    end
  end
end
