module Migratable
  class InvalidMigration < StandardError; end
  extend ActiveSupport::Concern

  included do
    has_one :object_migration_to, class_name: 'ObjectMigration', as: :from
    has_one :object_migration_from, class_name: 'ObjectMigration', as: :to

    has_one :migrated_to,
            through: :object_migration_to, source: :to, source_type: self.name
    has_one :migrated_from,
            through: :object_migration_from,
            source: :from,
            source_type: self.name

    validate :migration_is_not_circular

    def record_migration(to: nil, from: nil)
      if to.present? == from.present?
        raise InvalidMigration,
              "Must provide only one of either to or from. You provided: #{
                { to: to.inspect, from: from.inspect }
              }"
      end

      if to.present?
        if migrated_to.present?
          raise InvalidMigration,
                "#{self.class.name} #{id} has already been migrated to #{
                  migrated_to.id
                }"
        elsif to.migrated_from.present?
          raise InvalidMigration,
                "Cannot migrate to #{self.class.name} #{
                  to.id
                }, which already has a migrated_from recorded"
        end

        update!(migrated_to: to).tap { reload_migrated_to }
      else
        if migrated_from.present?
          raise InvalidMigration,
                "#{self.class.name} #{id} has already been migrated to #{
                  migrated_from.id
                }"
        elsif from.migrated_to.present?
          raise InvalidMigration,
                "Cannot migrate from #{self.class.name} #{
                  from.id
                }, which already has a migrated_to recorded"
        end

        update!(migrated_from: from).tap { reload_migrated_from }
      end
    rescue ActiveRecord::RecordInvalid => e
      raise InvalidMigration, e
    end

    private

    def migration_is_not_circular
      if migrated_to.present? && migrated_to == migrated_from
        errors.add(:migrated_to, "can't be the same as migrated_from")
      end
    end
  end
end
