module Transactions
  class Namer
    class << self
      def name_from_transfer(from:, to:)
        "From #{from.respond_to?(:nickname) ? from.nickname : from.name} > #{
          to.respond_to?(:nickname) ? to.nickname : to.name
        }"
      end
    end
  end
end
