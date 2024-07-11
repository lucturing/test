class AddAdminFrozenToCards < ActiveRecord::Migration[7.0]
  def change
    add_column :cards, :admin_frozen, :boolean, default: false, null: false
    add_column :cards, :admin_frozen_at, :datetime

    add_index :cards, :admin_frozen
  end
end
