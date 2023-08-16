module Features
  module Enablers
    class AutomationPlus
      attr_reader :owner

      delegate :household, to: :owner

      def initialize(owner:)
        @owner = owner
      end

      def process
        return false unless owner.is_a?(Team)
        Automation
          .where(account: household.teams.map(&:accounts).flatten)
          .deleted
          .update_all(activated_at: nil, deleted_at: nil)
      end
    end
  end
end
