desc 'Creates a miser account registered in TP'
task restore_goals_from_balance_at_close: :environment do
  def get_number
    n = nil
    while !n.is_a?(Integer)
      begin
        n = Integer(STDIN.gets.chomp)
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

  puts 'Enter account ID:'
  account_id = get_number
  account = Account.find_by(id: account_id)
  restorable_goals =
    account
      .goals
      .active
      .joins(:object_migration_to)
      .sort_by { |sa| -sa.balance_in_cents_at_close }
  account_summary = <<~MSG
  Account (##{account.id}): #{account.name}
    - #{account.users.map(&:email).join("\n  - ")}

  Restore the following goals? 
    - #{restorable_goals.map { |g| "#{g.nickname}: #{g.balance_in_cents_at_close}" }.join("\n  - ")}
  MSG
  puts account_summary
  unless get_confirm
    puts 'ok, exiting...'
    next
  end

  # get most up-to-date balances
  account.raw_balance_data(force_refresh: true)
  success = []
  fails = {}

  restorable_goals.each do |subaccount|
    xfer_amount = subaccount.balance_in_cents_at_close
    if xfer_amount.zero? || account.balances.checking_balance < xfer_amount
      fails[subaccount] =
        if xfer_amount.zero?
          'Closing balance was zero.'
        else
          'Not enough $$ to make transfer.'
        end
      next
    end

    puts "Creating book transfer for #{subaccount.nickname}..."
    Transfers::Creator
      .new(
        data: {
          amount_in_cents: xfer_amount,
          from_type: account.class.name,
          from_id: account.id,
          to_type: subaccount.class.name,
          to_id: subaccount.id,
          service: Transfer::DEFAULT_SERVICE,
          process_on: Date.current,
          process_now: true
        },
        user: account.primary_user
      )
      .tap do |creator|
        creator.create
        if creator.errors.present?
          fails[subaccount] = creator.errors
        else
          success << subaccount
        end
      end
  end

  puts <<~MSG
    Done!
    - #{success.count} Subaccounts restored
      - #{success.map(&:nickname).join("\n  - ")}
    - #{fails.count} Subaccounts not restored
      - #{fails.map { |subaccount, error| "#{subaccount.nickname}: #{error}" }.join("\n  - ")}
  MSG
end
