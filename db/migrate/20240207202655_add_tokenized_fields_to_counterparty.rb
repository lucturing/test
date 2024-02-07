class AddTokenizedFieldsToCounterparty < ActiveRecord::Migration[7.0]
  def change
    add_column :counterparties, :tokenized_card_number, :string
    add_column :counterparties, :tokenized_card_security_code, :string
  end
end
