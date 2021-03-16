namespace :reports do
  desc 'Pulls info on user age, location, relationship, and homeowner status'
  task demo_data_20210316: :environment do
    pfm_users = PfmUser.all
    # ignore negative & extremely low ages
    avg_user_age =
      pfm_users.where.not(age: nil).where('age > 17').average(:age).round

    primary_pfm_user_ids =
      Relationship.joins(:primary_user).pluck('users.pfm_user_id')
    count_by_state =
      pfm_users.select(:id).where(id: primary_pfm_user_ids).group(:state).count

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
