id = <ID>
slug = <SLUG>

user = User.find(id)
link = ReferralLink.find_by(slug: slug)
account = user.accounts.open.last

log =
  ReferralLog.create!(
    referral_link: link,
    referred_user: user,
    referred_account: account,
    token: "manually-created-#{SecureRandom.uuid}",
    converted_at: account.created_at
  )
