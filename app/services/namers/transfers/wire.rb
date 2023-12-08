module Namers
  module Transfers
    class Wire < Base
      def name
        "Sent funds to #{to.nickname}"
      end

      def predictive_name
        "Sending funds to #{to.nickname}"
      end
    end
  end
end
