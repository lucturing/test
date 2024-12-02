def backfill_automation_schedules
  Automation.active.not_deleted.map do |auto|
    auto.update(cached_schedule: auto.historical_and_upcoming_schedule)
  end
end

def backfill_paycheck_stream_schedules
  PaycheckStream.not_archived.not_promoted.with_automatable_frequency.map do |stream|
    stream.update(cached_schedule: stream.historical_and_upcoming_schedule)
  end
end
