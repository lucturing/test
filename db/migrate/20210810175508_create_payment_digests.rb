class CreatePaymentDigests < ActiveRecord::Migration[6.1]
  def change
    create_table :payment_digests do |t|
      t.datetime :delivered_at
      t.date :process_date
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    create_table :payment_digest_objects do |t|
      t.references :payment_digest, null: false, index: true
      t.references :payment, polymorphic: true, null: false, index: false
      
      t.timestamps
    end

    add_index :payment_digests, [:process_date, :user_id], unique: true
    add_index :payment_digest_objects, [:payment_id, :payment_type, :payment_digest_id], unique: true, name: :index_payment_digest_objects_on_payment_and_digest
  end
end
