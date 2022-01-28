module Fraud
  module Referrals
    class LogAnalyzer
      def initialize(log)
        @log = log
        detect_fraud
      end

      def hard_flag?
        false
      end

      def soft_flag?
        false
      end

      private

      def detect_fraud
        # detect hard lock conditions
        # if no hard fraud, look for soft lock conditions
        # detect soft lock conditions
      end
    end
  end
end
