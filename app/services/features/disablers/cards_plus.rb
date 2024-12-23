module Features
  module Disablers
    class CardsPlus
      attr_reader :owner

      def initialize(owner:)
        @owner = owner
      end

      def account
        @account ||= owner.accounts.first
      end

      def process
        return false unless owner.is_a?(Team)

        account.cards.not_canceled.map do |card|
          updater = Cards::UserLimitEditor.new(card:)
          updater.reset(period: LimitRestriction::PERIOD_MONTH)
          updater.reset(period: LimitRestriction::PERIOD_DAY)
        end
      end
    end
  end
end
