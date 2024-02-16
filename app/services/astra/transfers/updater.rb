module Astra
  module Transfers
    class Updater
      # This either accepts incoming data to update with
      # or can fetch its own if data is nil.

      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :astra_transfer, :errors, :user

      def initialize(astra_transfer:, data: nil)
        @astra_transfer = astra_transfer
        @user = astra_transfer.creator
        @data = data
        @errors = []
      end

      def process
        return false unless user
        ensure_authorization unless data.present?

        return false unless data.id

        astra_transfer.update(
          Astra::Transfers::ObjectMapper.map_to_local_schema(data: data)
        )

        StatusChangeHandler.new(astra_transfer: astra_transfer).process
      end

      def data
        @data ||= astra_transfer.upstream_data
      end
    end
  end
end
