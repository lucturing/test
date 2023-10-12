count = 0
Card
  .not_canceled
  .find_in_batches(batch_size: 1000)
  .each do |cards|
    puts "Enqueuing #{cards.count} cards (#{count} already processed)..."
    cards.each { |card| card.limit_restrictions.first&.enqueue_tp_sync }
    count += cards.count
    sleep 10
  end
