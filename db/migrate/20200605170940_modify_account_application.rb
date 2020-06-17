class ModifyAccountApplication < ActiveRecord::Migration[6.0]
  def change
    remove_column :account_applications, :profile_snapshot
    remove_column :account_applications, :external_id
    remove_column :account_applications, :user_id
    add_column :account_applications, :user_ids, :text, array: true
    add_column :account_applications, :tp_id, :string
    add_column :account_applications, :account_id, :integer
    add_column :account_applications, :product, :string

    add_index :account_applications, :user_ids, using: :gin
    add_index :account_applications, :account_id
  end
end
