begin
  Household
    .joins(:teams)
    .merge(Team.active.with_open_accounts)
    .distinct
    .find_each { |h| h.assign_roles_to_team_members }
end
