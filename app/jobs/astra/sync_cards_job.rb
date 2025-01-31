module Astra
  class SyncCardsJob < ActiveJob::Base
    queue_as :low

    def perform(user_id:)
      user = User.find_by(id: user_id)
      return unless user.present? && user.astra_access_token.present?

      Astra::Cards::Upserter.new(user:).process
    end
  end
end
