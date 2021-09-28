module Transfers
  module Handlers
    class Base
      attr_reader :transfer

      delegate :from, :to, :amount_in_cents, :service, to: :transfer

      def initialize(transfer:)
        @transfer = transfer
      end

      def amount_in_dollars
        '%.2f' % (amount_in_cents.to_f / 100)
      end

      def cancel!(msg: '')
        transfer.update(
          canceled_at: Time.now.utc,
          canceled_by_user: false,
          error_message: msg,
          status: 'canceled',
          processed_at: transfer.processed_at || Time.now.utc
        )
        if transfer.creator.is_a?(User) && !transfer.skip_notifications
          ActivityEvent.create(
            user: transfer.creator,
            event: Activity::Transfers::Canceled::EVENT,
            meta: {
              id: transfer.id
            }
          )
        end
      end
    end
  end
end
