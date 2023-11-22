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
      record = feature_accesses.create_or_find_by(owner: owner)
      record.update(activated_at: Time.current)
      enabler&.process
    end

    def disable
      record = feature_accesses.create_or_find_by(owner: owner)
      record.update(activated_at: nil)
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
        end
    end

    def enabler
      @enabler ||=
        if feature.name == TeamFeature::PAYCHECK_AUTOMATION
          Enablers::AutomationPlus.new(owner: owner)
        end
    end
  end
end
