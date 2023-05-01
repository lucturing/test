class AddPaycheckAutomationTeamFeature < ActiveRecord::Migration[6.1]
  def change
    TeamFeature.find_or_create_by(name: TeamFeature::PAYCHECK_AUTOMATION)
  end
end
