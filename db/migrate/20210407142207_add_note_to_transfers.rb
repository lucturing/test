class AddNoteToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :notes, :text
  end
end
