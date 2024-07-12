class AddCompanionsTeamFeature < ActiveRecord::Migration[7.0]
  def change
    TeamFeature.create(
      name: TeamFeature::COMPANIONS,
      description: 'Companions feature set for teams'
    )
  end
end
