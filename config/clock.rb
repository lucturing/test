require 'clockwork'
require './config/boot'
require './config/environment'

module Clockwork
  every(
    1.minute,
    'Minute Tasks',
    at: (0..59).map { |s| "*:#{s.to_s.length < 2 ? "0#{s}" : s}" },
    tz: 'UTC'
  ) do
    April::UpdaterJob.perform_later
    UptimeDetectorJob.perform_later
  end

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

  every(10.minutes, 'Account Updates', at: %w[**:00 **:20 **:40], tz: 'UTC') do
    Maintenance::Tasks.new.run_account_updates
  end
end
