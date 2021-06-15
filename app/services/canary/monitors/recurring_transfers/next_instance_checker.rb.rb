module Canary
  module Monitors
    module RecurringTransfers
      class NextInstanceChecker
        attr_reader :rt

        def initialize(recurring_transfer:)
          @rt = recurring_transfer
          check
        end

        def check
          return true if !rt.active?

          if next_exists?
            true
          else
            rt.create_next_transfer
            rt.reload
            next_exists?
          end
        end

        def next_exists?
          return true if !rt.active?

          Transfer.where(recurring_transfer_id: rt.id).where(
            'process_on > ?',
            Date.today
          ).not_canceled
        end
      end
    end
  end
end
