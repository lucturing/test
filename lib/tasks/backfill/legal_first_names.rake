namespace :backfill do
  desc 'Backfills Profile#legal_first_name fields based on current user first name'
  task legal_first_names: :environment do
    User.find_each do |user|
      next if user.legal_first_name.present?
      user.update!(legal_first_name: user.profile.legal_first_name)
    end
  end
end
