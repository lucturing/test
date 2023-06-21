class AddZetapayTeamFeatureFlag < ActiveRecord::Migration[7.0]
  def change
    TeamFeature.find_or_create_by!(name: TeamFeature::ZETA_PAY)
  end
end
