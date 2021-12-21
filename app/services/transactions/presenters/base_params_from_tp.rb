module Transactions
  module Presenters
    class BaseParamsFromTp
      def format(data:, bank_client:)
        d = OpenStruct.new(data)

        name = d.summary.present? ? d.summary : d.desc
        usable_type =
          if bank_client == Vault::Client::TP_MISER_KEY
            d.type || 'purchase'
          else
            d.type == 'hold' ? 'card' : d.type || 'purchase'
          end
        bank_timestamp =
          if d.extended_timestamp
            begin
              DateTime.parse(d.extended_timestamp)
            rescue StandardError
              nil
            end
          else
            nil
          end
        @base_params = {
          account_balance_in_cents: (BigDecimal(d.balance) * 100).to_i,
          amount_in_cents: (BigDecimal(d.amount) * 100).to_i,
          check_number: d.check_number,
          description: d.desc,
          fingerprint: d.fingerprint,
          name: name,
          original_name: name,
          original_description: d.desc,
          occurred_at: DateTime.parse(d.date),
          pending: false,
          tp_ach_id: d.ach_id,
          tp_book_id: d.book_id,
          tp_billpay_payment_id: d.billpay_payment_id,
          tp_check_id: d.check_id,
          tp_issued_check_id: d.issued_check_id,
          tp_type: usable_type,
          tp_wire_id: d.wire_id,
          tp_id: d.id,
          wire: d.wire,
          type_source: d.type_source,
          external_trace_id: d.trace_id,
          extended_timestamp: d.extended_timestamp,
          bank_timestamp: bank_timestamp,
          related_transfer_ids: d.related_transfer_ids || []
        }
      end
    end
  end
end
