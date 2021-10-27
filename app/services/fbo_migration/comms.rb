module FboMigration
  class Comms
    def send_close_warnings
      Account
        .miser
        .not_closed
        .map do |account|
          account.users.map { |user| send_warning_for_user(user) }
        end
    end

    def send_warning_for_user(user)
      status = UserStatus.new(user: user).status
      if status == 'skipped' || status == 'rejected'
        return # do nothing
      elsif status == 'completed'
        FboOptInMailer.account_closure_migration_complete(user: user).deliver
      elsif status == 'migration_needed'
        FboOptInMailer.account_closure_opted_in_not_migrated(user: user).deliver
      else
        FboOptInMailer.account_closure_non_opted_in(user: user).deliver
      end
    end
  end
end
