module Users
  class IdentitySyncJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      user = User.find(id)
      return true if user.demo?

      sync = Users::IdentitySync.new(user: user)
      sync.process

      if sync.success?
        return true
      else
        ErrorLog.create(
          location: "#{self.class}#process",
          source: user,
          message: 'Heimdall sync failed',
          escalation: ErrorLog::SRE_ESCALATION,
          data: {
            response: sync.response
          }
        )
        raise Exception.new('Heimdall sync failed')
      end
    end
  end
end
