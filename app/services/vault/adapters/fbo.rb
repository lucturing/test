module Vault
  module Adapters
    class Fbo
      def adapter
        @adapter ||=
          TreasuryPrimeApi.new(
            key: ENV['TP_FBO_KEY'],
            secret: ENV['TP_FBO_SECRET'],
            url: ENV['TP_FBO_URL'],
            context: Vault::Client::TP_FBO_KEY
          )
      end
    end
  end
end
