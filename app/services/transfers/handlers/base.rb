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
    end
  end
end
