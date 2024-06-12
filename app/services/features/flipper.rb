module Features
  class Flipper
    attr_reader :owner, :feature

    delegate :feature_accesses, :enabled_users, :enabled_teams, to: :feature

    def initialize(owner:, feature:)
      @owner = owner
      @feature = feature
    end

    def enable
      return true if enabled?
      return false if restricted_feature?
      record = feature_accesses.create_or_find_by(owner: owner)
      record.update(activated_at: Time.current)
      if owner.is_a?(Team)
        Sockets::Deliverer.new(
          obj: owner.household,
          event: Sockets::Deliverer::EVENTS[:household_update]
        ).process
      end
      enabler&.process
    end

    def disable
      record = feature_accesses.create_or_find_by(owner: owner)
      record.update(activated_at: nil)
      if owner.is_a?(Team)
        Sockets::Deliverer.new(
          obj: owner.household,
          event: Sockets::Deliverer::EVENTS[:household_update]
        ).process
      end
      disabler&.process
    end

    def enabled?
      if owner.is_a?(User)
        enabled_users.exists?(id: owner.id)
      elsif owner.is_a?(Team)
        enabled_teams.exists?(id: owner.id)
      else
        false
      end
    end

    def disabler
      @disabler ||=
        if feature.name == TeamFeature::PAYCHECK_AUTOMATION
          Disablers::AutomationPlus.new(owner: owner)
        elsif feature.name == TeamFeature::CARDS_PLUS
          Disablers::CardsPlus.new(owner: owner)
        elsif feature.name == TeamFeature::ADDITIONAL_OWNERS
          Disablers::AdditionalOwners.new(owner: owner)
        end
    end

    def enabler
      @enabler ||=
        if feature.name == TeamFeature::PAYCHECK_AUTOMATION
          Enablers::AutomationPlus.new(owner: owner)
        end
    end

    def restricted_feature?
      if feature.name == TeamFeature::ADDITIONAL_OWNERS
        owner.accounts.joint.empty?
      else
        return false
      end
    end
  end
end
