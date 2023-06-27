module Namers
  module Transfers
    class Book < Base
      include ApplicationHelper

      def name
        if zeta_pay?
          return(
            if for_destination_account?
              "#{transfer.creator.first_name} paid you"
            else
              "You paid #{to_account.owner_first_names}"
            end
          )
        end

        "moved #{cents_to_dollars_string amount_in_cents} to #{
          if has_owner_overlap?
            "#{to_account.owner_first_names.possessive} Zeta account"
          else
            "an external account (***#{to_account.mask})"
          end
        }"
      end

      def predictive_name
        # As we do not show prediction items for the destination account,
        # this assumes that the predictive name is for the source account
        return "Payment to #{to_account.owner_first_names}" if zeta_pay?

        "moving #{cents_to_dollars_string amount_in_cents} to #{has_owner_overlap? ? "#{to_account.owner_first_names.possessive} Zeta account" : "an external account (***#{to_account.mask})"}"
      end

      private

      def zeta_pay?
        transfer&.context == PaySomeone::Query::CONTEXT
      end

      def for_destination_account?
        # This is a transfer that hasn't been processed yet
        return false if tx.blank?

        if tx&.account_id == to_account.id
          true
        elsif tx&.account_id == from_account.id
          false
        end
      end
    end
  end
end
