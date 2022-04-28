module Namers
  module Transfers
    class CheckIssue < Base
      def name
        if tx&.credit?
          case status
          when 'expired'
            "Expired check — #{to.nickname}"
          when 'dishonored'
            "Dishonored check — #{to.nickname}"
          else
            "Refunded check — #{to.nickname}"
          end
        else
          "sent check to #{to.nickname}"
        end
      end

      def predictive_name
        "sending check to #{to.nickname}"
      end
    end
  end
end
