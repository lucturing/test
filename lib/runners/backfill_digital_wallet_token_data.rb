card_ids_to_backfill =
  CardEvent.where(message_type: 'token-activation-request').pluck(:card_id).uniq
cards = Card.active.where(id: card_ids_to_backfill)
cards.find_each do |card|
  Cards::SyncDigitalWalletTokensJob.perform_later(card_id: card.id)
end
