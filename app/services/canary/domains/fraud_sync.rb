module Canary
  module Domains
    class FraudSync < Base
      def counterparty_checker
        Monitors::FraudSync::CounterpartyChecker.new.process
      end
    end
  end
end
