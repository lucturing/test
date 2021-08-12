module Users
  class BirthdayJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile
        .where(date_of_birth: Date.current)
        .map do |profile|
          ActivityEvent.create(user: profile.user, event: 'birthday')
        end
    end
  end
end
