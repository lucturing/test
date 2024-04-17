module Companions
  class Destroyer
    attr_reader :companion, :deleter

    def initialize(companion:, deleter:)
      @companion = companion
      @deleter = deleter
    end

    def process
      companion
        .cards
        .not_canceled
        .map do |card|
          Cards::Terminator.new(
            card: card,
            reason: Card::OTHER,
            issue_new_card: false,
            skip_notifications: true
          ).process
        end

      companion.update(deleted_at: Time.current, deleter: deleter)
    end
  end
end
