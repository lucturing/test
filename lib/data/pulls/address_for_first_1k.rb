d = [
  [
    'ID',
    'Created At',
    'Primary User Name',
    'Partner Name',
    'Mailing Street',
    'Mailing Street 2',
    'Mailing City',
    'Mailing State',
    'Mailing Zip'
  ]
]

Account
  .not_demo
  .not_closed
  .order(:created_at)
  .first(1000)
  .map do |a|
    u = a.users.find_by(user_type: 'primary')
    u2 = u.onboarding_partner

    data = [a.id, a.created_at.to_date, u.name, u2.name]
    if u.profile.mailing_street_address_1.present?
      data << u.profile.mailing_street_address_1
      data << u.profile.mailing_street_address_2
      data << u.profile.mailing_city
      data << u.profile.mailing_state
      data << u.profile.mailing_zipcode
    else
      data << u.profile.street_address_1
      data << u.profile.street_address_2
      data << u.profile.city
      data << u.profile.state
      data << u.profile.zipcode
    end

    d << data
  end

d
