module FboMigration
  module Migrators
    class Rules < Base
      def process
        from_account
          .rules
          .active
          .map do |old_rule|
            next if old_rule.migration_to_completed?

            old_rule.dup.tap do |new_rule|
              begin
                effect = migrated_effect_for(old_rule)
                if effect.blank?
                  # skip if the effect points to an unmigrated/archived bill or goal
                  next
                end

                Rule.transaction(requires_new: true) do
                  new_rule.update!(account_ids: [to_account.id], effect: effect)
                  old_rule.complete_migration_to!(to: new_rule)
                end
              rescue ActiveRecord::RecordInvalid => exception
                errors << old_rule
              end
            end
          end

        success?
      end

      private

      def migrated_effect_for(rule)
        return rule.effect if rule.rule_type == 'category'

        field, id = rule.effect.first
        new_result = rule.result_object&.migrated_to
        return nil if new_result.blank?

        { field => new_result.id }
      end

      def success?
        errors.blank?.tap do |success|
          unless success
            ErrorLog.create(
              location: "#{self.class}#complete_migration_status_change",
              message: "#{self.class} encountered an error during migration",
              data: {
                errors: errors
              }
            )
          end
        end
      end
    end
  end
end
