desc 'Creates a miser account registered in TP'
task generate_miser_account: :environment do
  puts 'generating & opening account, team, and users'
  account =
    begin
      Fake::Generators::Account.new.generate
    rescue StandardError => e
      e
    end
  if account.is_a?(Account)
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
            "  SSN last 4: #{u.profile.ssn_last_4}",
            "  id: #{u.id}"
          ].join("\n")
        end
        .join("\n")
    }
    RESULT
  else
    puts "Unable to generate account: #{account}"
  end
end
