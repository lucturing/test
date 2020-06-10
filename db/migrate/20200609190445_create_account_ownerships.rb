class CreateAccountOwnerships < ActiveRecord::Migration[6.0]
  def change
    create_table :account_ownerships do |t|
      t.integer :user_id, null: false
      t.integer :account_id, null: false

      t.timestamps
    end

    add_index :account_ownerships, %i[user_id account_id], unique: true
    remove_column :accounts, :user_ids
  end
end
