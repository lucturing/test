class AddFieldsToCards < ActiveRecord::Migration[6.0]
  def change
    add_column :cards, :status, :string, null: false, default: 'pending'
    add_column :cards, :activated_at, :datetime
  end
end
