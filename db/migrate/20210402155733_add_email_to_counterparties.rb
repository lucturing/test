class AddEmailToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :email, :string
    add_column :bill_counterparties, :email, :string
  end
end
