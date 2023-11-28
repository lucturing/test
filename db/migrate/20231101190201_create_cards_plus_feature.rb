class CreateCardsPlusFeature < ActiveRecord::Migration[7.0]
  def change
    TeamFeature.create(
      name: TeamFeature::CARDS_PLUS,
      description: 'Cards+ feature set for teams'
    )
  end
end
