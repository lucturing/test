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
        send(action.to_sym)
      rescue NoMethodError => e
        # log this
        true
      end

      def sameday_batch_enqueued
        Escalations::Slack.send(
          "Sameday Transfers processed:\n#{
            args.ids.count
          } SAMEDAY transfers submitted to Treasury",
          channel: :cx
        )
      end

      def standard_batch_enqueued
        Escalations::Slack.send(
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
    end
  end
end
