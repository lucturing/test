class AddFieldsToPredictiveItems < ActiveRecord::Migration[6.0]
  def change
    add_column :prediction_items, :amount_in_cents, :integer, null: false
    add_column :prediction_items, :amount_type, :string, null: false
    add_column :prediction_items, :code, :string, null: false
  end
end
