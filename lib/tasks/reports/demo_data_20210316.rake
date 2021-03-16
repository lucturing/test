namespace :reports do
  desc 'Pulls info on user age, location, relationship, and homeowner status'
  task demo_data_20210316: :environment do
    ages =
      Profile.select(<<~SQL)
          EXTRACT(YEAR FROM AGE(date_of_birth))::INTEGER AS user_age
        SQL
        .map(&:user_age).compact

    avg_user_age = ages.sum / ages.length

    count_by_state =
      Profile.select(:id).joins(:user).where(users: { user_type: 'primary' })
        .group(:state).count

    count_by_status = Relationship.select(:id).group(:status).count

    keyword_pattern = /(property|proprty|properties|mortgage|mrtge)/i
    homeowners =
      Account.all.select do |account|
        names = account.trans.pluck(:name).uniq
        names.any? { |name| keyword_pattern.match?(name) }
      end

    puts "Average age: #{avg_user_age}"

    puts 'Number of couples per state:'
    count_by_state.each do |state, count|
      puts " - #{state.presence || 'N/A'}: #{count}"
    end

    puts 'Relationship status count:'
    count_by_status.each do |status, count|
      puts " - #{status.presence || 'N/A'}: #{count}"
    end

    puts "Number of homeowners: #{homeowners.count}"
  end
end
