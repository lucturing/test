class BackfillTeams < ActiveRecord::Migration[6.1]
  def up
    Account.find_each do |account|
      primary_user = account.users.find_by(user_type: 'primary')
      team_name = primary_user.team_name
      next if team_name.blank?
      team =
        Team.create!(
          name: team_name, group_type: 'couple', creator: primary_user
        )
      team.accounts << account
      team.members << account.users
    end
  end

  def down
    Team.destroy_all
  end
end
