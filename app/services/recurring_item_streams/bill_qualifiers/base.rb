module RecurringItemStreams
  module BillQualifiers
    class Base
      WHITELIST_CATEGORIES = [
        'rent/mortgage',
        'insurance',
        'loan payment',
        'utilities',
        'student loans',
        'education'
      ]

      EXCLUDED_CATEGORIES = [
        'cash',
        'eating out',
        'groceries',
        'personal care',
        'transportation',
        'ride share',
        'shopping',
        'travel'
      ]

      attr_reader :trans

      def initialize(trans:)
        @trans = trans
      end
    end
  end
end
