class DropProcessAtFromTransfers < ActiveRecord::Migration[6.1]
  def change
    remove_column :transfers, :process_at
  end
end
