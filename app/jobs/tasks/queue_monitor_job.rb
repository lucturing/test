# docs https://github.com/sidekiq/sidekiq/blob/main/lib/sidekiq/api.rb

module Tasks
  class QueueMonitorJob < ActiveJob::Base
    LATENCY_THRESHOLD = 60 # seconds
    queue_as :urgent

    def perform
      Sidekiq::Queue.all.map do |queue|
        if queue.latency > LATENCY_THRESHOLD
          return true if queue.name == 'low' && queue.latency < 300
          ErrorLog.create(
            message:
              "Queue #{queue.name} has #{queue.size} jobs waiting for #{queue.latency} seconds"
          )
        end
      end
    end
  end
end
