class ChangeTransFieldsForTp < ActiveRecord::Migration[6.0]
  def change
    remove_column :trans, :activity_type
    remove_column :trans, :gal_id
    add_column :trans, :tp_id, :string
    add_column :trans, :fingerprint, :string
    add_column :trans, :tp_ach_id, :string
    add_column :trans, :transfer_id, :integer
    add_column :trans, :account_balance_in_cents, :integer, limit: 8
    change_column :trans, :amount_in_cents, :integer, limit: 8, null: false
    add_column :trans, :wire_id, :string

    add_index :trans, :tp_id, unique: true
  end
end
