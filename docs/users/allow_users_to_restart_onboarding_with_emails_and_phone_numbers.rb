# Right now, to allow users to reapply and go through onboarding again, we have to retain
# their existing data fully intact, but we want to allow them to use their email and phone numbers
# they have - they likely have not changed.
# So we're gonna "archive" the email and phone number on the pfm user accounts and invitation

# u = User.find(ID)
# Invitation.where(email: u.email, u.onboarding_partner.email).map do |inv|
#   inv.update(email: inv.email + '-archived', phone_number: '1111111111')
# end

# u.pfm_user.update(email: u.email + '-archived', phone_number: nil)
# u.onboarding_partner.pfm_user.update(email: u.onboarding_partner.email + '-archived', phone_number: nil)
