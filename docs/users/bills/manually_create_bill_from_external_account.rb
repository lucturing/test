# find external account! Latest added external account for
# the institution the user's trying to link their card from
# ea = ExternalAccount.find(ID HERE)
user = ea.creator

creator =
  Bills::CreditCardCreator.new(
    external_account: ea,
    user: user,
    amount_basis: 'current',
    account: ea.account,
    reserve_mode: ::Bill.reserve_modes[:smart]
  )

creator.create

creator.bill
