module Canary
  module Domains
    class Counterparties < Base
      def auto_verification_checker
        Monitors::Counterparties::AutoVerificationChecker.new.process
      end
    end
  end
end
