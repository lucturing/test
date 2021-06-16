module Canary
  module Domains
    class Transfers
      attr_reader :evt, :args, :action

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
      end

      def process
        if args.async
          if args.wait_until
            UrgentAsyncJob.set(wait_until: args.wait_until)
          else
            UrgentAsyncJob
          end.perform_later(evt: evt, args: args.to_h.except(:async))
        else
          send(action.to_sym)
        end
      rescue NoMethodError => e
        ErrorLog.create(
          data: { evt: evt, args: args },
          location: 'Canary::Monitors::Domains::Transfers',
          message: "Undefined domain method ##{action}"
        )
      end

      def sameday_batch_enqueued
        Escalations::Slack.notify(
          "Sameday Transfers processed:\n#{
            args.ids.count
          } SAMEDAY transfers submitted to Treasury",
          channel: :cx
        )
      end

      def standard_batch_enqueued
        Escalations::Slack.notify(
          "Standard Transfers processed:\n#{
            args.external_count
          } Standard transfers submitted to Treasury\n#{
            args.book_count
          } book transfers processed by Zeta",
          channel: :cx
        )
      end

      def standard_batch_canceled_check
        args.ids.map do |id|
          if args.async
            UrgentAsyncJob.perform_later(
              evt: 'recurring_transfers.next_instance_checker', args: { id: id }
            )
          else
            Feeder.trigger(
              'recurring_transfers.next_instance_checker',
              { id: id }
            )
          end
        end
      end

      def failed_submit_checker
        Monitors::Transfers::FailedSubmitChecker.new.process
      end
    end
  end
end
