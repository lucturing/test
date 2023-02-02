module Users
  class BirthdayJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile
        .where('extract(month from date_of_birth) = ?', Date.current.month)
        .where('extract(day from date_of_birth) = ?', Date.current.day)
        .map do |profile|
          next unless profile.user && profile.user.accounts.open.present?
          ActivityEvent.create(user: profile.user, event: 'birthday')
        end
    end
  end
end
