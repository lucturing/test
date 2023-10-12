Card
  .not_canceled
  .pluck(:id)
  .each do |card_id|
    card = Card.find(card_id)
    card.limit_restrictions.first.enqueue_tp_sync
  end
