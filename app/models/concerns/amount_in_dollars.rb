module AmountInDollars
  include ApplicationHelper
  extend ActiveSupport::Concern

  included do
    def amount_in_dollars_string
      cents_to_dollars_string amount_in_cents
    end
  end
end
