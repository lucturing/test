require 'csv'
csv = CSV.read(File.open("#{Rails.root}/lib/data/jc_waitlist_emails.csv"))

csv.map do |row|
  email = row[0]
  unless BetaEmail.exists?(email: email)
    BetaEmail.create(email: email, creator: Admin.kevin)
  end
end
