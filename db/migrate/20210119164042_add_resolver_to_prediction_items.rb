class AddResolverToPredictionItems < ActiveRecord::Migration[6.0]
  def change
    add_column :prediction_items, :resolved_at, :datetime
    add_column :prediction_items, :resolution, :string
    add_column :prediction_items, :resolver_id, :integer
    add_column :prediction_items, :resolver_type, :string
    add_index :prediction_items, :resolved_at
  end
end
