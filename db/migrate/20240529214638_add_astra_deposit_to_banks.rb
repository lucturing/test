class AddAstraDepositToBanks < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :astra_deposit, :boolean, default: false
  end
end
