module Cards
  class SyncDigitalWalletTokensJob < ActiveJob::Base
    queue_as :low

    def perform(card_id:)
      card = Card.find_by(id: card_id)
      return unless card.present?

      Cards::SyncDigitalWalletTokens.new(card: card).process
    end
  end
end
