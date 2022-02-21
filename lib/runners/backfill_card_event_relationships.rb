Tran
  .where.not(card_event_id: nil)
  .find_each do |tx|
    tx.card_event&.update(
      tran_id: tx.id,
      tran_event_id:
        CardEvents::TranEventMatcher.new(tx.card_event).matched_tran_event&.id
    )
  end
