class AddAmountBasisToBills < ActiveRecord::Migration[6.0]
  def change
    add_column :bills, :amount_basis, :string
  end
end
