module Vault
  module Adapters
    class Miser
      def adapter
        @adapter ||=
          TreasuryPrimeApi.new(
            key: ENV['TP_API_KEY'],
            secret: ENV['TP_API_SECRET'],
            url: ENV['TP_API_URL'],
            context: Vault::Client::TP_MISER_KEY
          )
      end
    end
  end
end
