module Namers
  module Transfers
    class Book < Base
      include ApplicationHelper

      def name
        "moved #{cents_to_dollars_string amount_in_cents} to #{to.is_a?(Account) ? 'Zeta' : to.nickname}"
      end

      def predictive_name
        "moving #{cents_to_dollars_string amount_in_cents} to #{to.is_a?(Account) ? 'Zeta' : to.nickname}"
      end
    end
  end
end
