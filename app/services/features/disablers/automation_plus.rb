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
          .active
          .map do |automation|
            Automations::Destroyer.new(automation: automation).process
            automation.update(deleted_by_feature_disabler: true)
          end
      end
    end
  end
end
