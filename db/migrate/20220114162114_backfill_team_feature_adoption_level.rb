class BackfillTeamFeatureAdoptionLevel < ActiveRecord::Migration[6.1]
  def change
    Team.find_each do |team|
      ::Teams::FeatureAdoptionLevel.update(team: team)
    end
  end
end
