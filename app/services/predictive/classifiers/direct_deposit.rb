module Predictive
  module Classifiers
    class DirectDeposit
      CATEGORY_KEY = 'paycheck'

      class << self
        # at some point, this should classify recurring income in the set, e.g. if the set spans 3 months of data
        def extract_from_set(set)
          set.select { |tx| new(tx: tx).matches? }
        end
      end

      attr_reader :tx

      def initialize(tx:)
        @tx = tx
      end

      def matches?
        tx.original_category == CATEGORY_KEY &&
          tx.amount_in_cents > Tran::MICRODEPOSIT_THRESHOLD
      end
    end
  end
end
