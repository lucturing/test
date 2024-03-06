class CreateTeamFeatureForAo < ActiveRecord::Migration[7.0]
  def change
    TeamFeature.create(
      name: TeamFeature::ADDITIONAL_OWNERS,
      description: 'Adding additional owners to accounts in the team'
    )
  end
end
