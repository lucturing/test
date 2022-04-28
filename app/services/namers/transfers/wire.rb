module Namers
  module Transfers
    class Wire < Base
      def name
        "sent funds to #{to.nickname}"
      end

      def predictive_name
        "sending funds to #{to.nickname}"
      end
    end
  end
end
