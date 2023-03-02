Team
  .includes(:members)
  .with_vip_accounts
  .find_each do |team|
    team.members.each do |user|
      Referrals::Vip.new(user: user, team: team).enable
    end
  end
