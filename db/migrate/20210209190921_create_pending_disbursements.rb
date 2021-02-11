class CreatePendingDisbursements < ActiveRecord::Migration[6.0]
  def change
    create_table :pending_disbursements do |t|
      t.integer :tran_id, null: false
      t.integer :transfer_id, null: false
      t.string :target_type, null: false
      t.integer :target_id, null: false
      t.date :process_on, null: false
      t.datetime :processed_at
      t.integer :amount_in_cents, null: false

      t.timestamps
    end

    add_index :pending_disbursements, :tran_id
    add_index :pending_disbursements, :transfer_id
    add_index :pending_disbursements, %i[target_type target_id]
    add_index :pending_disbursements,
              %i[tran_id target_type target_id],
              unique: true, name: 'pending_disb_tran_target_uniq'
    add_index :pending_disbursements, :process_on
    add_index :pending_disbursements, :processed_at
  end
end
