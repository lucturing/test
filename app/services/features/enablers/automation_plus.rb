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
          .where(
            account: household.teams.map(&:accounts).flatten,
            deleted_by_feature_disabler: true
          )
          .deleted
          .map do |automation|
            automation.update(
              deleted_by_feature_disabler: false,
              deleted_by: nil,
              activated_at: nil,
              deleted_at: nil,
              deleter: nil
            )
            automation.automation_rules.map do |r|
              r.update(deleted_at: nil)
              r.create_automation_instances
            end
          end
      end
    end
  end
end
