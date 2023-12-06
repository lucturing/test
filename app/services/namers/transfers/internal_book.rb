module Namers
  module Transfers
    class InternalBook < Base
      include ApplicationHelper

      def from_line
        if from.is_a?(Account)
          from.nickname
        else
          "#{from.emoji} #{from.nickname.first(4)}"
        end
      end

      def to_line
        if transfer.source.is_a?(AutomationInstance) &&
             transfer.source.automation_disbursements.count > 1
          'multiple locations'
        else
          if to.is_a?(Account)
            to.nickname
          else
            "#{to.emoji} #{to.nickname.first(4)}"
          end
        end
      end

      def name
        "Moved #{from_line} > #{to_line}"
      end

      def predictive_name
        "Moving #{from_line} > #{to_line}"
      end
    end
  end
end
