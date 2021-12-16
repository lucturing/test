module Canary
  module Domains
    class Transfers < Base
      def send_batch_notification
        Escalations::Slack.notify(
          "#{args.service.capitalize} #{args.provider} transfers processed:\n#{args.count}",
          channel: :eng
        )
      end

      def standard_batch_canceled_check
        Transfer
          .where(id: args.ids)
          .from_recurring
          .pluck(:recurring_transfer_id)
          .map do |id|
            if args.async
              UrgentAsyncJob.perform_later(
                evt: 'recurring_transfers.next_instance_checker',
                args: {
                  id: id
                }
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
        Monitors::Transfers::FailedSubmitChecker.new(service: args.service)
          .process
      end

      def upstream_parity_checker
        Monitors::Transfers::ExternalBook::UpstreamParityChecker.new.process
      end
    end
  end
end
