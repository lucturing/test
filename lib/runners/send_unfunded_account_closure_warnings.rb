ids = []
ids.each do |id|
  Mailers::UnfundedAccountClosureWarningJob.perform_later(user_id: id)
end
