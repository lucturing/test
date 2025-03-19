require 'clockwork'
# require './config/boot'
# require './config/environment'

module Clockwork
  # every(2.minutes, '2 Minute Tasks') { Tasks::QueueMonitorJob.perform_later }

  every(
    10.minutes,
    '10 Minute Tasks',
    at: %w[**:00 **:10 **:20 **:30 **:40 **:50]
  ) { Maintenance::Tasks.new.run_ten_minutes }

  every(1.hour, 'Hourly Maintenance Tasks', at: '*:00', tz: 'UTC') do
    Maintenance::Tasks.new.run_hourly
  end

  every(1.day, 'Daily Maintenance Tasks', at: '05:00', tz: 'EST') do
    Maintenance::Tasks.new.run_daily
  end
end
