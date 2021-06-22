module Canary
  module Domains
    class CheckDeposits < Base
      def stalled_checker
        Monitors::CheckDeposits::StalledChecker.new.process
      end

      def failed_submit_checker
        Monitors::CheckDeposits::FailedSubmitChecker.new.process
      end

      def upstream_parity_checker
        Monitors::CheckDeposits::UpstreamParityChecker.new.process
      end
    end
  end
end
