module FboMigration
  module Utils
    module DisbursementMigrator
      def new_obj_for(obj)
        if obj.is_a?(Counterparty)
          obj # counterparties dont change
        else
          # Other options are Account, Subaccount, Goal
          obj.migrated_to
        end
      end

      def migrate_disbursements(from:, to:)
        return unless from.disbursements.present?

        from.disbursements.map do |db|
          new_db = db.dup
          new_db.effects =
            db.effects.map do |effect|
              old_to =
                effect['to_type'].constantize.find_by(id: effect['to_id'])
              next unless old_to
              if old_to.is_a?(Goal) || old_to.is_a?(Subaccount)
                next if old_to.archived?
              end
              new_to = old_to.migrated_to
              next unless new_to
              {
                to_id: new_to.id,
                to_type: new_to.class.to_s,
                amount_in_cents: effect['amount_in_cents']
              }
            end
          new_db.source = to
          new_db.save!
        end
      end
    end
  end
end
