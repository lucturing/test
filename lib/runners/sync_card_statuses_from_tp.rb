require 'csv'

to_update = Card.activated.where('updated_at < ?', 1.day.ago)

results =
  CSV.generate do |csv|
    csv << %w[card_id initial_status updated_status errors]

    to_update.find_each do |card|
      begin
        initial_status = card.status
        updater = Cards::Updater.new(card: card)
        updater.process
        card.reload
        csv << [card.id, initial_status, card.status, updater.errors.join('; ')]
      rescue StandardError => e
        csv << [card&.id, initial_status, card.status, e.message]
      end
    end
  end
