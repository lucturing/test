namespace :notify do
  desc 'Sends reminder alerts to miser account holders who have no opted in to FBO.'
  task fbo_opt_in_reminder: :environment do
    message = <<~MSG
    Which alert should be sent?
    1. 🦾 Lemme upgrade you. (Scheduled for Aug 31)
      - Our accounts are getting fancier features! Opt-in before Sept 24 to continue using Zeta.
    2. ⚠️  Alert: We're upgrading! (Scheduled for Sep 8)
      - To continue using Zeta, please opt into your new account by Sept 24. Tap here to get started.
    3. ⚠️ Last Chance Notice: Action Needed
      - To keep using Zeta Joint Cards - new account opt-in is required by September 24th.
    MSG

    puts message

    n = get_num

    activity =
      {
        1 => Activity::FboMigration::FirstOptInReminder,
        2 => Activity::FboMigration::SecondOptInReminder,
        3 => Activity::FboMigration::ThirdOptInReminder
      }[
        n
      ]

    accounts_pending_opt_in =
      Account
        .not_closed
        .miser
        .joins(:users)
        .left_outer_joins(:object_migration_to)
        .where(object_migration_to: { id: nil })
        .group('accounts.id')

    users_to_notify =
      User
        .joins(:accounts)
        .left_outer_joins(:fbo_pending_migration)
        .where(accounts: accounts_pending_opt_in)
        .where(fbo_pending_migrations: { completed_at: nil })
        .where('last_app_version >= ?', 288)
        .group('users.id')

    user_counts =
      users_to_notify.each_with_object(
        { total: 0, partial: 0, unstarted: 0 }
      ) do |u, memo|
        if u.requires_fbo_opt_in && u.partner&.requires_fbo_opt_in
          memo[:unstarted] += 1
        elsif u.requires_fbo_opt_in
          memo[:partial] += 1
        end

        memo[:total] += 1
      end

    message = <<~MSG
      Accounts pending opt-in:
      * Total: #{user_counts[:total]}
      * Partially opted-in: #{user_counts[:partial]}
      * Unstarted: #{user_counts[:unstarted]}
    MSG
    puts message
    puts "Send #{activity.name} push notification to these #{user_counts[:total]} users?"
    if get_confirm
      puts 'Sending...'
      users_to_notify.find_each do |user|
        ActivityEvent.create!(event: activity::EVENT, user: user)
      end
      puts 'DONE'
    else
      puts 'Ok, never mind then! See ya later'
    end
  end

  def get_num
    n = nil
    while !n.is_a?(Integer)
      begin
        input = Integer(STDIN.gets.chomp)
        if input.in?([1, 2, 3])
          n = input
        else
          puts 'Please enter 1, 2, or 3'
        end
      rescue ArgumentError
        puts "That's not a number."
      end
    end

    return n
  end

  def get_confirm
    confirm = nil
    while !confirm.in?([true, false])
      begin
        input = STDIN.gets.chomp
        if input.in?(%w[y n])
          confirm = input == 'y'
        else
          puts 'Please enter y or n.'
        end
      end
    end

    return confirm
  end
end
