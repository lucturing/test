module Namers
  module Transfers
    class Ach < Base
      def name
        if transfer.context == 'paysomeone'
          "sent ACH to #{to.nickname}"
        else
          if transfer_direction == DIRECTIONS[:incoming]
            "added funds to #{to.nickname}"
          else
            "sent funds to #{to.nickname}"
          end
        end
      end

      def predictive_name
        if transfer.context == 'paysomeone'
          "sending ACH to #{to.nickname}"
        else
          if transfer_direction == DIRECTIONS[:incoming]
            "adding funds to #{to.nickname}"
          else
            "sending funds to #{to.nickname}"
          end
        end
      end
    end
  end
end
