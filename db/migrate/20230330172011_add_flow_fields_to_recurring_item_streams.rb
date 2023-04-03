class AddFlowFieldsToRecurringItemStreams < ActiveRecord::Migration[6.1]
  def change
    add_column :recurring_item_streams, :flow, :string, null: false, default: 'bill'
    add_column :recurring_item_streams, :primary_date, :date
    add_column :recurring_item_streams, :secondary_date, :date
    add_index :recurring_item_streams, :flow
  end
end
