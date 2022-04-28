module Namers
  module Transfers
    class ZetaAch < Base
      include ApplicationHelper

      def name
        "moved #{cents_to_dollars_string amount_in_cents} to Zeta"
      end

      def predictive_name
        "moving #{cents_to_dollars_string amount_in_cents} to Zeta"
      end
    end
  end
end
