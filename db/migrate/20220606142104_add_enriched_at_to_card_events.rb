class AddEnrichedAtToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :card_events, :enriched_at, :datetime
  end
end
