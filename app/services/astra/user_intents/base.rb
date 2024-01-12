module Astra
  module UserIntents
    class Base
      def initialize(user:)
        @user = user
        @errors = []
      end

      def vault_client
        @vault_client ||= Vault::Client.new
      end
    end
  end
end
