module Astra
  module Routines
    class ObjectMapper
      class << self
        def map_to_local_schema(data:)
          {
            active: data.active,
            amount_in_cents: (BigDecimal(data.amount, 2) * 100).to_i,
            astra_created_at: data.created,
            astra_id: data.id,
            astra_type: data.type,
            blocked: data.blocked,
            debit_fee_percent: data.debit_fee_percent,
            destination_id: data.destination_id || data.destination&.id,
            destination_user_id: data.destination_user_id,
            name: data.name,
            payment_route: data.payment_route,
            source_id: data.source_id || data.source&.id,
            start_at: data.start_date,
            status: data.status
          }
        end
      end
    end
  end
end
