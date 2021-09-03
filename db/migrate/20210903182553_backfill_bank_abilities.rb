class BackfillBankAbilities < ActiveRecord::Migration[6.1]
  def change
    lcb = Bank.find_by(name: 'LendingClub Bank')
    piermont = Bank.find_by(name: 'Piermont Bank')

    lcb.update(
      physical_cards: true,
      virtual_cards: false,
      wires: false,
      mrdc: true
    )

    piermont.update(
      physical_cards: true,
      virtual_cards: true,
      wires: true,
      mrdc: false
    )
  end
end
