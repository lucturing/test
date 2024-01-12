module Astra
  class TokenRefreshJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find_by(id: user_id)
        return unless user.present?
        Astra::UserIntents::Authorizer.new(user: user).refresh_authorization
      else
        # Get users whos refresh token expires within the next 2 days and refresh them
        # well before they expire and we need to re-authorize.
        User
          .where(astra_refresh_token: Time.current..2.days.from_now)
          .pluck(:id)
          .map { |id| Astra::TokenRefreshJob.perform_later(user_id: id) }
      end
    end
  end
end
