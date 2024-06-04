module Astra
  module Cards
    class Destroyer
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :counterparty, :errors, :response

      def initialize(counterparty:)
        @counterparty = counterparty
        @errors = []
      end

      def user
        counterparty.creator
      end

      def process
        ensure_authorization
        return false if errors.any?
        return false unless response.success?

        if response.success?
          counterparty.update(astra_status: 'removed')
        else
          ErrorLog.create(
            message: 'Astra card deletion failed',
            source: counterparty,
            location: "#{self.class.name}#process",
            data: {
              response: response
            }
          )
        end
      end

      def response
        @response ||=
          vault_client.astra_cards_api.delete(
            id: counterparty.astra_id,
            access_token: user.astra_access_token
          )
      end
    end
  end
end
