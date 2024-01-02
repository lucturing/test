module Namers
  module Transfers
    class Ach < Base
      def name
        if transfer.context == 'paysomeone'
          "Sent ACH to #{to.nickname}"
        else
          if transfer_direction == DIRECTIONS[:incoming]
            "Added funds to #{to.nickname}"
          else
            "Sent funds to #{to.nickname}"
          end
        end
      end

      def predictive_name
        if transfer.context == 'paysomeone'
          "Sending ACH to #{to.nickname}"
        else
          if transfer_direction == DIRECTIONS[:incoming]
            "Adding funds to #{to.nickname}"
          else
            "Sending funds to #{to.nickname}"
          end
        end
      end
    end
  end
end
