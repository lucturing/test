class AddClientCodeToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :client_code, :string

    Bank.find_by(name: 'LendingClub Bank').update(client_code: 'miser')
    Bank.find_by(name: 'Piermont Bank').update(client_code: 'fbo')
  end
end
