begin
  teams_with_fake_partners =
    Team
      .joins(:members)
      .where(
        users: {
          pfm_user_id:
            PfmUser.where("email LIKE 'fake-partner%@askzeta.com'").pluck(:id)
        }
      )

  teams_with_fake_partners.each do |t|
    Teams::FakePartnerRemover.new(team: t).process
  end
end
