module Canary
  module Domains
    class RecurringTransfers
      attr_reader :evt, :args, :action, :obj

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
        @obj = RecurringTransfer.find_by(id: @args.id)
      end

      def process
        send(action.to_sym)
      rescue NoMethodError => e
        # log this
        true
      end

      def next_instance_checker
        return true if !obj.active?

        monitor =
          Monitors::RecurringTransfers::NextInstanceChecker.new(
            recurring_transfer: obj
          )
        monitor.process
        unless monitor.next_exists?
          Escalations::Sre.new.send(
            'Recurring Transfer not generating next instance',
            { recurring_transfer_id: obj.id }
          )
        end
      end
    end
  end
end
