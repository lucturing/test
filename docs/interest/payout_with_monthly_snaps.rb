stopprettier)

MonthlyAccountSnapshot.where(month: 9, year: 2022, interest_processed_at: nil).find_each do |mas|
  Accounts::InterestProcessor.new(snapshot: mas).process
end
