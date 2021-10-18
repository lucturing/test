desc 'Creates a miser account registered in TP'
task generate_miser_account: :environment do
  puts 'generating & opening account, team, and users'
  account =
    begin
      Fake::Generators::Account.new.generate
    rescue StandardError => e
      e
    end

  unless account.is_a?(Account)
    puts "Unable to generate account: #{account}"
    next
  end

  puts 'Opting users into FBO and opening new account'
  account.users.each do |u|
    FboMigration::OptIn.new(
      u,
      { ssn_token: u.profile.ssn_token, ssn_last_4: u.profile.ssn_last_4 }
    ).process
  end

  FboMigration::AccountCreatorJob.perform_now(account_id: account.id)
  account.enable_for_migrating

  puts <<~RESULT
    account_id: #{account.id} (#{account.tp_id})
    users:
    #{
    account
      .users
      .map do |u|
        [
          "- email: #{u.email}",
          "  name: #{u.name}",
          '  password: P@ssw0rd',
          "  id: #{u.id}"
        ].join("\n")
      end
      .join("\n")
  }
  RESULT
end
