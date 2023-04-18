users_with_open_accounts_and_blank_dobs = nil
begin
  users_with_open_accounts_and_blank_dobs =
    User
      .joins(:accounts, :profile)
      .where(accounts: { status: 'open' })
      .where(profile: { date_of_birth: nil })
end

client = Vault::Client.new(context: 'fbo').person_application_api

users_with_open_accounts_and_blank_dobs.each do |user|
  pa = user.person_applications.approved.last
  next unless pa.present?
  response = client.get(id: pa.external_id)
  dob = Date.parse(response.data.date_of_birth)
  user.profile.update(date_of_birth: dob) if dob.present?
end
