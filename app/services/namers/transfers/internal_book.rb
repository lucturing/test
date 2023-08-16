module Namers
  module Transfers
    class InternalBook < Base
      include ApplicationHelper

      def name
        if transfer.source.is_a?(AutomationInstance) &&
             transfer.source.automation_disbursements.count > 1
          "moved #{cents_to_dollars_string amount_in_cents} to multiple locations"
        else
          "moved #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
        end
      end

      def predictive_name
        "moving #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
      end
    end
  end
end
