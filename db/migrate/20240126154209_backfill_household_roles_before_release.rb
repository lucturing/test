class BackfillHouseholdRolesBeforeRelease < ActiveRecord::Migration[7.0]
  def change
    # Want this to happen before the new code is released to avoid any
    # temporary gaps in household roles
    Household
      .joins(:teams)
      .merge(Team.active.with_open_accounts)
      .distinct
      .find_each { |h| h.assign_roles_to_team_members }
  end
end
