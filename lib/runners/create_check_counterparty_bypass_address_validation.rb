user = User.find ???

params = {
  context: PaySomeone::Query::CONTEXT,
  email: nil,
  name: NAME HERE,
  payment_method: 'check',
  account_address:
    Address::Domestic.new(
      street_line_1: XXX,
      street_line_2: nil,
      city: YYY,
      state: 'CA',
      postal_code: ZZZ
    )
}

creator = Counterparties::ManualCreator.new(params: params, user: user)
counterparty = creator.counterparty
counterparty.save
counterparty.accessible_counterparties.create(
  user: counterparty.creator,
  added_by_id: counterparty.creator.id
)
counterparty
  .creator
  .partners
  .map do |partner|
    counterparty.accessible_counterparties.create(
      user: partner,
      added_by_id: counterparty.creator.id
    )
  end
