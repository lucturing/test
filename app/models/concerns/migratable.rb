module Migratable
  class InvalidMigration < StandardError
  end
  extend ActiveSupport::Concern

  included do
    has_one :object_migration_to, class_name: 'ObjectMigration', as: :from
    has_one :object_migration_from, class_name: 'ObjectMigration', as: :to

    has_one :migrated_to,
            through: :object_migration_to,
            source: :to,
            source_type: self.name
    has_one :migrated_from,
            through: :object_migration_from,
            source: :from,
            source_type: self.name

    validate :migration_is_not_circular

    def self.record_migration!(to: nil, from: nil)
      invalid =
        [to, from].any? { |record| record.blank? || !record.is_a?(self) }
      if invalid
        raise InvalidMigration,
              "To and from must both be instances of #{self.name}. You provided: #{from.class} ##{from.id} (from), #{to.class} ##{to.id} (to)"
      end

      ObjectMigration.create!(
        to: to,
        from: from,
        started_at: Time.current,
        completed_at: Time.current
      )
    rescue ActiveRecord::RecordInvalid => e
      raise InvalidMigration, e
    end

    def has_migration?
      object_migration_from&.present? || object_migration_to&.present?
    end

    def migration_to_completed?
      object_migration_to&.completed? && migrated_to.present? || false
    end

    def migration_to_started?
      object_migration_to&.started? || false
    end

    def start_migration_to!(to: nil)
      if existing_migration_to.blank?
        create_object_migration_to!(
          { to: to, started_at: Time.current }.compact
        )
      elsif migrated_to.blank? || migrated_to == to
        existing_migration_to.update!(to: to)
        existing_migration_to.mark_started!
      else
        raise InvalidMigration,
              "Migration already started for #{self.class.name} #{id}"
      end
    end

    def complete_migration_to!(to: nil)
      if existing_migration_to.blank?
        create_object_migration_to!(
          to: to,
          started_at: Time.current,
          completed_at: Time.current
        )
      elsif migrated_to.blank? || migrated_to == to
        existing_migration_to.update!(to: to)
        existing_migration_to.mark_completed!
      else
        raise InvalidMigration,
              "Migration already started for #{self.class.name} #{id}"
      end
    end

    private

    def migration_is_not_circular
      if migrated_to.present? && migrated_to == migrated_from
        errors.add(:migrated_to, "can't be the same as migrated_from")
      end
    end

    def existing_migration_to
      @existing_migration_to ||= object_migration_to
    end
  end
end
