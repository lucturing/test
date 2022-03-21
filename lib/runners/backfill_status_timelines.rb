Account
  .fbo
  .not_closed
  .not_pending_closure
  .joins(:trans)
  .pluck(:id)
  .each do |id|
    Transactions::Backfills::StatusTimelineJob.perform_later(account_id: id)
  end
