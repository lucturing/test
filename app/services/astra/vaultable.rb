module Astra
  module Vaultable
    extend ActiveSupport::Concern

    included do
      def vault_client
        @vault_client ||= Vault::Client.new
      end
    end
  end
end
