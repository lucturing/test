module Users
  class AnniversaryPromptJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile.where(anniversary: nil).where(
        created_at: 1.month.ago.beginning_of_day..1.month.ago.end_of_day
      ).includes(user: :accounts).map do |profile|
        next unless profile.user.accounts.present?

        ActivityEvent.create(
          user: profile.user,
          event: 'add_anniversary'
        )
      end
    end
  end
end
