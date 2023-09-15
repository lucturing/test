module Cards
  class SyncDigitalWalletTokens
    attr_reader :card

    def initialize(card:)
      @card = card
    end

    def process
      card.tp_digital_wallet_token_data&.each do |tp_data|
        DigitalWallet::TokenUpserter.new(tp_data: tp_data, card: card).process
      end
    end
  end
end
