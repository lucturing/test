module Companions
  class TpUpdaterJob < ActiveJob::Base
    queue_as :low
    sidekiq_options retry: 5

    def perform(companion_id:)
      companion = Companion.find(companion_id)
      companion.upstream_updater.process

      if companion.upstream_updater.errors.present?
        ErrorLog.create(
          data: updater.errors,
          source: companion,
          message: 'Updating companion in TP failed',
          location: "#{self.class}#perform",
          escalation: ErrorLog::SRE_ESCALATION
        )
        raise SafeJobRetryError, 'Updating companion in TP failed'
      end
    end
  end
end
