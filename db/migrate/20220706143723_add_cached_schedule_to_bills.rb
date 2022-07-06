class AddCachedScheduleToBills < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :cached_schedule, :jsonb, default: []
    add_column :bills, :emoji, :string, default: '🦄', null: false
  end
end
