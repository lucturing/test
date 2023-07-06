module Users
  class AnniversaryJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile
        .where('extract(month from anniversary) = ?', Date.current.month)
        .where('extract(day from anniversary) = ?', Date.current.day)
        .map do |profile|
          ActivityEvent.create(user: profile.user, event: 'anniversary')
        end
    end
  end
end
