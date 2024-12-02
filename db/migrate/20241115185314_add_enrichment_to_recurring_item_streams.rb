class AddEnrichmentToRecurringItemStreams < ActiveRecord::Migration[7.0]
  def change
    add_column :recurring_item_streams, :bureau_vendor_id, :integer
    add_column :recurring_item_streams, :bureau_vendor_matcher_id, :integer
    add_column :recurring_item_streams, :bureau_category, :string
    add_column :recurring_item_streams, :bureau_emoji, :string
    add_column :recurring_item_streams, :bureau_enriched_at, :datetime
  end
end
