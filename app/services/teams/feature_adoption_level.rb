module Teams
  class FeatureAdoptionLevel
    CODES = {
      0 => 'not_funded',
      1 => 'funded_1',
      2 => 'funded_2',
      3 => 'funded_3'
    }.freeze

    attr_reader :team

    def self.code(level)
      CODES[level]
    end

    def self.update(team:)
      new_level = new(team: team).derive
      team.update(feature_adoption_level: new_level)
      if team.saved_change_to_feature_adoption_level?
        team
          .members
          .pluck(:id)
          .each do |user_id|
            Notifications::Event.instrument(
              Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED,
              user_id: user_id,
              team_id: team.id
            )
          end
      end
    end

    def initialize(team:)
      @team = team.reload # make sure we have fresh relational data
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
