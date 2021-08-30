namespace :notify do
  desc 'Sends reminder alerts to miser account holders who have no opted in to FBO.'
  task fbo_opt_in_reminder: :environment do
    message = <<~MSG
    Which alert should be sent?
    1. 🦾 Lemme upgrade you. (Scheduled for Aug 31)
      - Our accounts are getting fancier features! Opt-in before Sept 24 to continue using Zeta.
    2. ⚠️  Alert: We're upgrading! (Scheduled for Sep 8)
      - To continue using Zeta, please opt into your new account by Sept 24. Tap here to get started.
    MSG

    puts message

    n = get_num
    binding.pry
  end

  def get_num
    n = nil
    while !n.is_a?(Integer)
      begin
        input = Integer(STDIN.gets.chomp)
        if input.in?([1, 2])
          n = input
        else
          puts 'Please enter 1 or 2.'
        end
      rescue ArgumentError
        puts "That's not a number."
      end
    end

    return n
  end
end
