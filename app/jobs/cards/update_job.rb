module Cards
  class UpdateJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        card = Card.find_by(id: id)
        Cards::Updater.new(card: card).process if card
      else
        Cards::Updater.enqueue
      end
    end
  end
end
