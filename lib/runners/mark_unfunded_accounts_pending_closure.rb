account_ids = []
account_ids.each do |id|
  Accounts::AccountClosureJob.perform_later(account_id: id)
end
