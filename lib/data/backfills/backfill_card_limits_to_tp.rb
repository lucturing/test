Card
  .virtual
  .activated
  .each do |card|
    card.limit_restrictions.each do |lr|
      Limits::SyncJob.perform_later(limit_restriction_id: lr.id)
    end
  end
