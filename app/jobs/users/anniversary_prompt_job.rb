module Users
  class AnniversaryPromptJob < ActiveJob::Base
    queue_as :low

    def perform
      Profile.where(anniversary: nil).where(
        "created_at < ?", 1.month.ago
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
