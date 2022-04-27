# This is for tracked-only payments.
# For autopay, see Namers::Transfers::Ach or Namers::Transfers::CheckIssue

module Namers
  class BillPayment < Base
    delegate :to, :status, to: :source

    def name
      if source.is_a?(BillPayment)
        source.bill.name
      elsif source.is_a?(Bill)
        source.name
      elsif source.is_a?(Transfer)
        source.bill_payment&.bill&.name
      else
        source.bill&.name || 'Upcoming Bill'
      end
    end

    def predictive_name
      name
    end

    def description
      "Due #{source.due_date}"
    end
  end
end
