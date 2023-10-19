Card.activated.map do |card|
  card.limit_restrictions.map do |lr|
    Limits::SyncJob.perform_later(limit_restriction_id: lr.id)
  end
end
