module Astra
  module Routines
    class ObjectMapper
      class << self
        def map_to_local_schema(data:)
          {
            astra_id: data.id,
            status: data.status,
            name: data.name,
            amount_in_cents: (BigDecimal(data.amount_in_cents) * 100).to_i,
            source_id: data.source['id'],
            destination_id: data.destination['id'],
            destination_user_id: data.destination['user_id'],
            start_at: data.start_at,
            astra_created_at: data.created_at,
            active: data.active,
            payment_route: data.payment_route,
            astra_type: data.type,
            blocked: data.blocked,
            debit_fee_percent: data.debit_fee_percent
          }
        end
      end
    end
  end
end
