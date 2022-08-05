class CreateBankFeatures < ActiveRecord::Migration[6.1]
  def change
    create_table :bank_features do |t|
      t.integer :account_id, null: false
      t.string :name, null: false
      t.datetime :activated_at
      t.integer :admin_overrider_id

      t.timestamps
    end

    add_index :bank_features, [:account_id, :name], unique: true
    add_index :bank_features, :activated_at
  end
end
