class AddInternalCounterpartyIdToCards < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :internal_counterparty_id, :string
  end
end
