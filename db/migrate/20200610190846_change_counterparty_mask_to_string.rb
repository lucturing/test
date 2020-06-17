class ChangeCounterpartyMaskToString < ActiveRecord::Migration[6.0]
  def change
    change_column :counterparties, :mask, :string
  end
end
