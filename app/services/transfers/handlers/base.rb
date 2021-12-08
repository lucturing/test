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
        transfer.cancel!(error_message: msg, by_user: false)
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
