class AddLimitTimestampsToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :update_initial_limit_at, :datetime
    add_column :cards, :updated_initial_limit_at, :datetime
    add_index :cards, [:update_initial_limit_at, :updated_initial_limit_at], name: 'limit_timestamps'
  end
end
