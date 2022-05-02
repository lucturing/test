module Transfers
  module Handlers
    class Base
      attr_reader :transfer

      delegate :from, :to, :amount_in_cents, :service, to: :transfer

      def initialize(transfer:)
        @transfer = transfer
      end

      def account
        @account ||= transfer.account
      end

      def amount_in_dollars
        '%.2f' % (amount_in_cents.to_f / 100)
      end

      def cancel!(msg: '', nsf: false, cancelation_code: nil)
        transfer.cancel!(
          error_message: msg,
          by_user: false,
          cancelation_code: cancelation_code
        )

        if transfer.creator.is_a?(User) && !transfer.skip_notifications
          ActivityEvent.create(
            user: transfer.creator,
            event:
              if nsf
                Activity::Transfers::CanceledNsf::EVENT
              else
                Activity::Transfers::Canceled::EVENT
              end,
            meta: {
              id: transfer.id
            }
          )
        end
      end
    end
  end
end
