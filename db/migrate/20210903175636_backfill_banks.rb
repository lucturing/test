class BackfillBanks < ActiveRecord::Migration[6.1]
  def change
    lcb = Bank.create(
      name: 'LendingClub Bank',
      full_name: 'LendingClub Bank, N.A., Member FDIC',
      street_address_1: '1 Harbor St.',
      street_address_2: 'Ste 102',
      city: 'Boston',
      state_abbr: 'MA',
      postal_code: '02210'
    )

    piermont = Bank.create(
      name: 'Piermont Bank',
      full_name: 'Piermont Bank, N.A., Member FDIC',
      street_address_1: '4 Bryant St.',
      street_address_2: '3rd Fl',
      city: 'New York',
      state_abbr: 'NY',
      postal_code: '10018'
    )

    Account.miser.update_all(bank_id: lcb.id)
    Account.fbo.update_all(bank_id: piermont.id)
  end
end
