module Teams
  class FeatureAdoptionLevel
    attr_reader :team

    def self.update(team:)
      new_level = new(team: team).derive
      team.update(feature_adoption_level: new_level)
    end

    def initialize(team:)
      @team = team
    end

    def derive
      [team.feature_adoption_level, level].max
    end

    private

    def level
      [funding_initiated?, goals?, bills?].select(&:present?).count
    end

    def funding_initiated?
      team.accounts.any? { |a| a.funding_initiated? }
    end

    def goals?
      team.accounts.any? { |a| a.goals.present? }
    end

    def bills?
      team.accounts.any? { |a| a.bills.present? }
    end
  end
end
