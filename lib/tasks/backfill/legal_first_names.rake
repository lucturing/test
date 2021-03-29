namespace :backfill do
  desc 'Backfills Profile#legal_first_name fields based on current user first name'
  task legal_first_names: :environment do
    User.find_each do |user|
      user.profile.update!(legal_first_name: user.first_name)
    end
  end
end
