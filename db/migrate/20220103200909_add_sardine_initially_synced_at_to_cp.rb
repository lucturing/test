class AddSardineInitiallySyncedAtToCp < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :sardine_initially_synced_at, :datetime
    Counterparty.update_all('sardine_initially_synced_at = sardine_synced_at')
  end
end
