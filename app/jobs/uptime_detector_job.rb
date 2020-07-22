class UptimeDetectorJob < ActiveJob::Base
  queue_as :urgent

  def perform
    Treasury::UptimeDetector.check
  end
end
