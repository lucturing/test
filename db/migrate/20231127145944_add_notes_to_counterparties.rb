class AddNotesToCounterparties < ActiveRecord::Migration[7.0]
  def change
    add_column :counterparties, :internal_notes, :string
  end
end
