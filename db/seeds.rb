puts 'Creating Admins'
Admin.create(
  first_name: 'System',
  last_name: 'Account',
  email: 'engineering@askzeta.com',
  password: 'P@ssw0rd'
) unless Admin.exists?(email: 'engineering@askzeta.com')

Admin.create(
  first_name: 'Kevin',
  last_name: 'Hopkins',
  email: 'kevin@askzeta.com',
  password: 'P@ssw0rd'
) unless Admin.exists?(email: 'kevin@askzeta.com')

Admin.create(
  first_name: 'Aditi',
  last_name: 'Shekar',
  email: 'aditi@askzeta.com',
  password: 'P@ssw0rd'
) unless Admin.exists?(email: 'aditi@askzeta.com')

Admin.create(
  first_name: 'Jessica',
  last_name: 'Skeete',
  email: 'jessica@askzeta.com',
  password: 'P@ssw0rd'
) unless Admin.exists?(email: 'jessica@askzeta.com')

Admin.create(
  first_name: 'Onex',
  last_name: 'Gonzales',
  email: 'onex@askzeta.com',
  password: 'P@ssw0rd'
) unless Admin.exists?(email: 'onex@askzeta.com')

puts 'Admin creation completed - BE SURE TO CHANGE PASSWORDS'

puts 'Creating Users'
User.create(
  pfm_user: PfmUser.kevin
) unless User.exists?(pfm_user: PfmUser.kevin)

puts 'User creation completed - BE SURE TO CHANGE PASSWORDS'

puts 'Creating Products'
Product.create(name: 'Sandbox Checking', external_id: 15100) unless Product.exists?(external_id: 15100)

puts 'Products created'