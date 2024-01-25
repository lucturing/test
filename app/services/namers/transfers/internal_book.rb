module Namers
  module Transfers
    class InternalBook < Base
      include ApplicationHelper

      def from_line
        return '' unless from.present?
        if from.is_a?(Account)
          'ATS'
        elsif from.is_a?(Counterparty)
          # this happens from Transfers::Disbursers::*
          "#{from.nickname.first(6)}"
        else
          "#{from.emoji} #{from.nickname.first(4)}"
        end
      end

      def to_line
        if transfer.source.is_a?(AutomationInstance)
          if transfer.source.automation_disbursements.count > 1
            "Moved #{cents_to_dollars_string amount_in_cents} to multiple locations"
          else
            "Moved #{cents_to_dollars_string amount_in_cents} to #{to.nickname}"
          end
        elsif transfer.disbursements.count >= 1
          if transfer.disbursements.count == 1
            effect = transfer.disbursements.first.effects.first
            if effect
              location =
                transfer.account.subaccounts.find_by(id: effect['to_id'])
              if location
                "#{location.emoji} #{location.nickname.first(4)}"
              else
                'multiple locations'
              end
            else
              'multiple locations'
            end
          else
            'multiple locations'
          end
        else
          to.is_a?(Account) ? 'ATS' : "#{to.emoji} #{to.nickname.first(4)}"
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
