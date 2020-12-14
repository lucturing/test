class ModifyBalanceSnapshotsToBePolymorphic < ActiveRecord::Migration[6.0]
  def change
    rename_column :balance_snapshots, :account_id, :obj_id
    add_column :balance_snapshots, :obj_type, :string

    add_index :balance_snapshots, %i[obj_type obj_id]
    BalanceSnapshot.update_all(obj_type: 'Account')
  end
end
