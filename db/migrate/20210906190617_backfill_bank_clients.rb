class BackfillBankClients < ActiveRecord::Migration[6.1]
  def change
    Bank.find_by(name: 'LendingClub Bank').update(bank_client: 'miser')
    Bank.find_by(name: 'Piermont Bank').update(bank_client: 'fbo')
  end
end
