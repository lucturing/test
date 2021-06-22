class ChangeDefaultStatusOfCards < ActiveRecord::Migration[6.1]
  def change
    change_column :cards, :status, :string, null: false, default: 'unactivated'
    Card.update_all(status: 'unactivated')
    add_index :cards, :status
  end
end
