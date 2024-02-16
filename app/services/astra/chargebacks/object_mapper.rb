module Astra
  module Chargebacks
    class ObjectMapper
      class << self
        def map_to_local_schema(data:)
          {
            action_status: data.status,
            cb_id: data.cb_id,
            astra_created_at: data.created,
            exception_code: data.exception_code,
            exception_description: data.exception_description,
            exception_id: data.exception_id,
            exception_settled_amount_in_cents:
              (BigDecimal(data.exception_settled_amount) * 100).to_i,
            exception_type: data.exception_type,
            merchant_reference_id: data.merchant_reference_id,
            network_id: data.network_id,
            original_creation_date: data.original_creation_date,
            original_processed_date: data.original_processed_date,
            original_settlement_amount_in_cents:
              (BigDecimal(data.original_settlement_amount, 2) * 100).to_i,
            status_date: data.status_date,
            astra_updated_at: data.updated,
            astra_user_id: data.user_id
          }
        end
      end
    end
  end
end
