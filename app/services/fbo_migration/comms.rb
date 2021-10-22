module FboMigration
  class Comms
    def send_close_warnings
      Account
        .miser
        .not_closed
        .map do |account|
          account.users.map do |user|
            status = UserStatus.new(user: user).status
            if status == 'completed'
              FboOptInMailer.account_closure_migration_complete(user: user)
                .deliver
            elsif status == 'migration_needed'
              FboOptInMailer.account_closure_opted_in_not_migrated(user: user)
                .deliver
            elsif status == 'not_opted_in'
              FboOptInMailer.account_closure_non_opted_in(user: user).deliver
            end
          end
        end
    end
  end
end
