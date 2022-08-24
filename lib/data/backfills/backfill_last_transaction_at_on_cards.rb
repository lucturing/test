cards_to_update = Tran.where.not(card_id: nil).distinct(:card_id).pluck(:card_id)

Card.where(id: cards_to_update).find_each do |card|
  card.update(last_transaction_at: card.trans.order(occurred_at: :desc).last.occurred_at
end