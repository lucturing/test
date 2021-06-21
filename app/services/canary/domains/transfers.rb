module Canary
  module Domains
    class Transfers < Base
      def sameday_batch_enqueued
        Escalations::Slack.notify(
          "Sameday Transfers processed:\n#{
            args.ids&.count
          } SAMEDAY transfers submitted to Treasury",
          channel: :cx
        )
      end

      def standard_batch_enqueued
        Escalations::Slack.notify(
          "Standard Transfers processed:\n#{
            args.external_ids&.count
          } Standard transfers submitted to Treasury\n#{
            args.book_ids&.count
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
