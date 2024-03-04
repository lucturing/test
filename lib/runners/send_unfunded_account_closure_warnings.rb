account_ids = []
account_ids.each do |id|
  Mailers::UnfundedAccountClosureWarningJob.perform_later(account_id: id)
end
