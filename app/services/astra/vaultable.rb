module Astra
  module Vaultable
    included do
      def vault_client
        @vault_client ||= Vault::Client.new
      end
    end
  end
end
