module Canary
  module Domains
    class CardEvents < Base
      def tran_matchup_checker
        Monitors::CardEvents::TranMatchupChecker.new.process
      end
    end
  end
end
