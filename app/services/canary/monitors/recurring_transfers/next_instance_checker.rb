module Canary
  module Monitors
    module RecurringTransfers
      class NextInstanceChecker
        attr_reader :rt

        def initialize(recurring_transfer:)
          @rt = recurring_transfer
        end

        def process
          return true if !rt.active? || next_exists?

          rt.create_next_transfer
          rt.reload
          unless next_exists?
            Escalations::Sre.notify(
              'Recurring Transfer is not generating next instance',
              { recurring_transfer_id: rt.id }
            )
            ErrorLog.create(
              data: { id: rt.id },
              location:
                'Canary::Monitors::RecurringTransfers::NextInstanceChecker',
              message: 'Recurring Transfer is not generating next instance',
              no_notify: true,
              source: rt
            )
          end
        end

        def next_exists?
          return true if !rt.active?

          Transfer.where(recurring_transfer_id: rt.id).where(
            'process_on > ?',
            Date.current
          ).not_canceled
        end
      end
    end
  end
end
