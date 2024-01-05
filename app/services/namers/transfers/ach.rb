module Namers
  module Transfers
    class Ach < Base
      def name
        if transfer.context == 'paysomeone'
          "Sent ACH to #{to.nickname}"
        else
          if transfer_direction == DIRECTIONS[:incoming]
            if transfer
                 .recurring_transfer
                 &.automations
                 &.active
                 &.not_deleted
                 &.any?
              "Added funds to Team #{to.team.name}"
            else
              "Added funds to #{to.nickname}"
            end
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
            if transfer
                 .recurring_transfer
                 &.automations
                 &.active
                 &.not_deleted
                 &.any?
              "Adding funds to Team #{to.team.name}"
            else
              "Adding funds to #{to.nickname}"
            end
          else
            "Sending funds to #{to.nickname}"
          end
        end
      end
    end
  end
end
