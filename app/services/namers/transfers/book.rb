module Namers
  module Transfers
    class Book < Base
      include ApplicationHelper

      def name
        "moved #{cents_to_dollars_string amount_in_cents} to #{
          if has_owner_overlap?
            "#{to_account.owner_first_names.possessive} Zeta account"
          else
            "an external account (***#{to_account.mask})"
          end
        }"
      end

      def predictive_name
        "moving #{cents_to_dollars_string amount_in_cents} to #{has_owner_overlap? ? "#{to_account.owner_first_names.possessive} Zeta account" : "an external account (***#{to_account.mask})"}"
      end
    end
  end
end
