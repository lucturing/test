module Users
  class AnniversaryJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile.where(anniversary: Date.today).map do |profile|
        ActivityEvent.create(
          user: profile.user,
          event: 'anniversary'
        )
      end
    end
  end
end
