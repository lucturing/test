module Astra
  class Utils
    class << self
      def api_client
        ApiClient.astra
      end

      def institution_id
        'astra_ins_221'
      end

      def balance_webhook_name
        'balance_update'
      end
    end
  end
end
