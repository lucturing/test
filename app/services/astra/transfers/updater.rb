module Astra
  module Transfers
    class Updater < Base
      attr_reader :astra_transfer, :errors

      def initialize(astra_transfer:)
        @astra_transfer = astra_transfer
        @user = astra_transfer.creator
        @errors = []
      end

      def process
        true
        ensure_authorization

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
