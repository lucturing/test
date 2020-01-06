module Maintenance
  class Tasks
    def p_time
      Time.now.utc.in_time_zone("Pacific Time (US & Canada)")
    end

    def run_hourly
      true
    end

    def run_daily
      Alerter::ExpireJob.perform_later
      true
    end
  end
end