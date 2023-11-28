module Features
  module Disablers
    class AutomationPlus
      attr_reader :owner

      def initialize(owner:)
        @owner = owner
      end

      def process
        return false unless owner.is_a?(Team)
        Automation
          .where(account: owner.accounts)
          .map do |automation|
            Automations::Destroyer.new(automation: automation).process
          end
      end
    end
  end
end
