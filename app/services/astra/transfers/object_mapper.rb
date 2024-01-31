module Astra
  module Transfers
    class ObjectMapper
      class << self
        def map_to_local_schema(data:)
          {
            astra_id: data.id,
            routine_type: data.routine_type,
            routine_name: data.routine_name,
            astra_routine_id: data.routine_id,
            client_correlation_id: data.client_correlation_id,
            astra_source_id: data.source_id,
            astra_destination_id: data.destination_id,
            astra_destination_user_id: data.destination_user_id,
            amount_in_cents: (BigDecimal(data.amount, 2) * 100).to_i,
            payment_type: data.payment_type,
            initiated_at: data.initiated,
            astra_updated_at: data.updated,
            estimated_clearing_date: data.estimated_clearing_date,
            astra_settlement_reason: data.settlement_reason,
            failure_reason: data.failure_reason,
            status: data.status
          }
        end
      end
    end
  end
end
