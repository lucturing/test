tx_ids = %w[]
api = Vault::Client.new(context: 'fbo').card_event_api

results = nil

begin
  results =
    CSV.generate do |csv|
      csv << %w[tran_id card_event_id tp_response]
      tx_ids.each do |tx_id|
        CardEvent
          .where(tran_id: tx_id)
          .each do |card_event|
            resp = api.find(id: card_event.external_id).data.to_h
            csv << [tx_id, card_event.id, resp.to_json]
          end
      end
    end
end
