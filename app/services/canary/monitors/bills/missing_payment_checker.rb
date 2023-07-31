module Canary
  module Monitors
    module Bills
      class MissingPaymentChecker
        class << self
          def analyze_all
            problem_children =
              Bill
                .active
                .where.not(
                  id: Bill.active.with_next_outstanding_bill_payment.select(:id)
                )
                .where.not(source_type: 'ExternalAccount')
                .select do |b|
                  b
                    .bill_payments
                    .where('due_date >= ?::DATE', Date.current)
                    .empty?
                end
            if problem_children.any?
              log(
                "Found #{problem_children.count} bills with missing payments",
                { bill_ids: problem_children.map(&:id) }
              )
            end
          end

          def log(message, data)
            unless ENV['SERVER_ENV'] == 'preprod'
              ErrorLog.create(
                data: data,
                location: self.class,
                message: message
              )
            end
          end
        end
      end
    end
  end
end
