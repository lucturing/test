class CreateAstraChargebacks < ActiveRecord::Migration[7.0]
  def change
    create_table :astra_chargebacks do |t|
      t.integer :astra_transfer_id, null: false
      t.string :action_status, null: false
      t.string :cb_id, null: false
      t.datetime :astra_created_at
      t.string :exception_code
      t.date :exception_date
      t.string :exception_description
      t.string :exception_id
      t.integer :exception_settled_amount_in_cents
      t.string :exception_type
      t.string :merchant_reference_id
      t.string :network_id
      t.date :original_creation_date
      t.date :original_processed_date
      t.integer :original_settled_amount_in_cents
      t.date :status_date
      t.datetime :astra_updated_at
      t.string :astra_user_id

      t.timestamps
    end

    add_index :astra_chargebacks, :astra_transfer_id
    add_index :astra_chargebacks, :cb_id, unique: true
  end
end
